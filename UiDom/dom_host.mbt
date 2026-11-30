/// - **Overlay**: raii-async — Browser DOM host (`mount_in_element`, `mount_by_id`, `hydrate_by_id`, `hydrate_or_mount_by_id`, `BrowserRouter`) over `opraying/js`.

///|
/// Typed error raised when mounting or hydrating a browser DOM container fails.
#derive(Eq, Debug)
pub(all) suberror UiHtmlMountError {
  ElementNotFound(String)
  InvalidHydrationJson(String)
  DomOperationFailed(String)
}

///|
pub impl Show for UiHtmlMountError with fn output(self, logger) {
  match self {
    ElementNotFound(id) => {
      logger.write_string("ElementNotFound(\"")
      logger.write_string(id)
      logger.write_string("\")")
    }
    InvalidHydrationJson(msg) => {
      logger.write_string("InvalidHydrationJson(\"")
      logger.write_string(msg)
      logger.write_string("\")")
    }
    DomOperationFailed(msg) => {
      logger.write_string("DomOperationFailed(\"")
      logger.write_string(msg)
      logger.write_string("\")")
    }
  }
}

///|
/// Handle to a live mounted browser root supporting manual dispatch, settling, and teardown.
pub struct MountedDomRoot[Model, Msg] {
  priv tree : @Ui.MountedTree[Model, Msg]
  priv dispose_all : () -> Unit
}

///|
/// Read the current root `Model` of the mounted browser app.
pub fn[Model, Msg] MountedDomRoot::model(
  self : MountedDomRoot[Model, Msg],
) -> Model {
  self.tree.model()
}

///|
/// Dispatch a typed `Msg` into the mounted browser app.
pub fn[Model, Msg] MountedDomRoot::send(
  self : MountedDomRoot[Model, Msg],
  msg : Msg,
) -> Unit {
  self.tree.send(msg)
}

///|
/// Drain pending async commands and queries and flush any resulting DOM patches.
pub async fn[Model, Msg] MountedDomRoot::settle(
  self : MountedDomRoot[Model, Msg],
) -> Unit {
  self.tree.settle()
}

///|
/// Unmount the browser app, cancel all DOM event listeners and subscriptions, and dispose child components.
pub fn[Model, Msg] MountedDomRoot::dispose(
  self : MountedDomRoot[Model, Msg],
) -> Unit {
  (self.dispose_all)()
}

///|
fn extract_event_payload(ev : @Event.Event) -> @Ui.DomEventPayload {
  let ev_any = @JsRuntime.any(ev)
  let key_any = ev_any.get_prop("key")
  let key = if @JsRuntime.is_nullish(key_any) {
    ""
  } else {
    key_any.to_string()
  }
  let target_any = match ev.target() {
    Some(t) => @JsRuntime.any(t)
    None => @JsRuntime.undefined()
  }
  let val_any = if @JsRuntime.is_nullish(target_any) {
    @JsRuntime.undefined()
  } else {
    target_any.get_prop("value")
  }
  let value = if @JsRuntime.is_nullish(val_any) {
    ""
  } else {
    val_any.to_string()
  }
  let checked_any = if @JsRuntime.is_nullish(target_any) {
    @JsRuntime.undefined()
  } else {
    target_any.get_prop("checked")
  }
  let checked = if @JsRuntime.is_nullish(checked_any) {
    false
  } else {
    checked_any.cast()
  }
  @Ui.DomEventPayload::make(value~, checked~, key~)
}

///|
fn clear_element_children(el : @Dom.Element) -> Unit {
  while true {
    match el.first_child() {
      Some(child) => ignore(el.remove_child(child)) catch { _ => break }
      None => break
    }
  }
}

///|
fn build_dom_node(
  doc : @Dom.Document,
  node : @Ui.RenderedNode,
  parent : @Dom.Node,
  subs : Array[@JsRuntime.Subscription],
  refs : Map[String, @Dom.Element],
) -> Unit {
  match node {
    REmpty => ()
    RText(s) =>
      try {
        let tn = doc.create_text_node(s)
        ignore(parent.append_child(tn.as_node()))
      } catch {
        _ => ()
      }
    RFragment(items) =>
      for c in items {
        build_dom_node(doc, c, parent, subs, refs)
      }
    RElement(tag~, ref_name~, attrs~, props~, events~, children~, ..) =>
      try {
        let el = doc.create_element(tag)
        match ref_name {
          Some(rname) => refs[rname] = el
          None => ()
        }
        for pair in attrs {
          el.set_attribute(pair.0, pair.1)
        }
        let el_any = el.as_any()
        for pair in props {
          match pair.1 {
            Str(s) => el_any.set_prop_safe(pair.0, @JsRuntime.any(s))
            Bool(b) => el_any.set_prop_safe(pair.0, @JsRuntime.any(b))
            Num(n) => el_any.set_prop_safe(pair.0, @JsRuntime.any(n))
          }
        }
        let target = el.as_event_target()
        for ev_entry in events {
          let ev_name = ev_entry.0
          let pd = ev_entry.1
          let cb = ev_entry.2
          let sub = target.on(ev_name, fn(raw_ev) {
            if pd == Always {
              raw_ev.prevent_default() catch {
                _ => ()
              }
            }
            let payload = extract_event_payload(raw_ev)
            cb(payload)
            if pd == WhenHandled && payload.is_default_prevented() {
              raw_ev.prevent_default() catch {
                _ => ()
              }
            }
          })
          subs.push(sub)
        }
        for c in children {
          build_dom_node(doc, c, el.as_node(), subs, refs)
        }
        ignore(parent.append_child(el.as_node()))
      } catch {
        _ => ()
      }
  }
}

///|
/// Decode an optional hydration JSON string into `Json?`, raising `InvalidHydrationJson` on malformed JSON.
pub fn decode_hydration_json(raw : String?) -> Json? raise UiHtmlMountError {
  match raw {
    None => None
    Some(text) => {
      let trimmed = text.trim().to_owned()
      if trimmed == "" {
        None
      } else {
        Some(@UiHtml.parse_hydration_state(trimmed)) catch {
          err => raise InvalidHydrationJson(err.to_string())
        }
      }
    }
  }
}

///|
/// Read the current browser path (`pathname + search + hash`) from `window.location`.
pub fn current_browser_url() -> String {
  try {
    let loc = @Window.location()
    loc.pathname() + loc.search() + loc.hash()
  } catch {
    _ => "/"
  }
}

///|
/// Mount `comp` inside an existing `@Dom.Element`, optionally seeding SSR `hydrated_state`.
pub fn[Props, Model, Msg] mount_in_element(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  hydrated_state? : Json,
) -> MountedDomRoot[Model, Msg] {
  let rt = @Ui.RuntimeContext::new(
    initial_url=current_browser_url(),
    hydrated_state?,
  )
  let refs : Map[String, @Dom.Element] = Map([])
  let active_subs : Array[@JsRuntime.Subscription] = []
  let tree = @Ui.MountedTree::mount(comp, props, rt)
  let flush_dom = () => {
    for s in active_subs {
      s.cancel()
    }
    active_subs.clear()
    refs.clear()
    clear_element_children(container)
    let rendered = tree.render()
    build_dom_node(doc, rendered, container.as_node(), active_subs, refs)
  }
  rt.set_host_effect_handler(fn(kind, target, arg) {
    match kind {
      "html_focus" =>
        match refs.get(target) {
          Some(el) => {
            ignore(
              el
              .as_any()
              .call("focus", FixedArray::make(0, @JsRuntime.undefined())),
            )
            "true"
          }
          None => "false"
        }
      "html_blur" =>
        match refs.get(target) {
          Some(el) => {
            ignore(
              el
              .as_any()
              .call("blur", FixedArray::make(0, @JsRuntime.undefined())),
            )
            "true"
          }
          None => "false"
        }
      "router_push" =>
        try {
          let hist = @Window.history()
          hist.push_state(@JsRuntime.undefined(), "", url=arg)
          "navigated"
        } catch {
          _ => "blocked"
        }
      "router_replace" =>
        try {
          let hist = @Window.history()
          hist.replace_state(@JsRuntime.undefined(), "", url=arg)
          "navigated"
        } catch {
          _ => "blocked"
        }
      "router_back" =>
        try {
          @Window.history().back()
          "navigated"
        } catch {
          _ => "blocked"
        }
      "router_forward" =>
        try {
          @Window.history().forward()
          "navigated"
        } catch {
          _ => "blocked"
        }
      _ => ""
    }
  })
  let popstate_sub : Ref[@JsRuntime.Subscription?] = Ref(None)
  try {
    let win = @Window.window()
    let et : @Event.EventTarget = @JsRuntime.any(win).cast()
    let sub = et.on("popstate", fn(_) { rt.notify_url(current_browser_url()) })
    popstate_sub.val = Some(sub)
  } catch {
    _ => ()
  }
  rt.set_on_dirty(flush_dom)
  flush_dom()
  {
    tree,
    dispose_all: () => {
      match popstate_sub.val {
        Some(s) => s.cancel()
        None => ()
      }
      for s in active_subs {
        s.cancel()
      }
      active_subs.clear()
      tree.dispose()
    },
  }
}

///|
/// Mount `comp` into the DOM element with `id` on `doc`.
pub fn[Props, Model, Msg] mount_by_id(
  doc : @Dom.Document,
  id : String,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
) -> MountedDomRoot[Model, Msg] raise UiHtmlMountError {
  let el = doc.get_element_by_id(id) catch {
    err => raise DomOperationFailed(err.to_string())
  }
  match el {
    Some(container) => mount_in_element(doc, container, comp, props)
    None => raise ElementNotFound(id)
  }
}

///|
/// Hydrate `comp` into the DOM element with `id` using the SSR JSON payload in `script_id`
/// (with zero client refetches for hydrated `"~query"` cache entries).
pub fn[Props, Model, Msg] hydrate_by_id(
  doc : @Dom.Document,
  id : String,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  script_id~ : String = @UiHtml.HYDRATION_SCRIPT_ID,
) -> MountedDomRoot[Model, Msg] raise UiHtmlMountError {
  let el = doc.get_element_by_id(id) catch {
    err => raise DomOperationFailed(err.to_string())
  }
  let container = match el {
    Some(c) => c
    None => raise ElementNotFound(id)
  }
  let raw_json : String? = try {
    match doc.get_element_by_id(script_id) {
      Some(s_el) => s_el.as_node().text_content()
      None => None
    }
  } catch {
    _ => None
  }
  let hydrated = decode_hydration_json(raw_json)
  match hydrated {
    Some(state) =>
      mount_in_element(doc, container, comp, props, hydrated_state=state)
    None => mount_in_element(doc, container, comp, props)
  }
}

///|
/// Hydrate `comp` when an SSR hydration script exists, or fall back cleanly to `mount_by_id`.
pub fn[Props, Model, Msg] hydrate_or_mount_by_id(
  doc : @Dom.Document,
  id : String,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  script_id~ : String = @UiHtml.HYDRATION_SCRIPT_ID,
) -> MountedDomRoot[Model, Msg] raise UiHtmlMountError {
  hydrate_by_id(doc, id, comp, props, script_id~)
}
