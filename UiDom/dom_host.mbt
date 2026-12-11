/// - **Overlay**: raii-async — Browser DOM host with in-place keyed reconciliation, zero-destroy SSR hydration, SVG namespaces, top-layer popovers, and router interception over `opraying/js`.

///|
const SVG_NS : String = "http://www.w3.org/2000/svg"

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
priv enum FlatVNode {
  FText(String)
  FDynText(() -> String)
  FElement(
    tag~ : String,
    key~ : String?,
    ref_name~ : String?,
    attrs~ : Array[(String, String)],
    dyn_attrs~ : Array[(String, () -> String)],
    props~ : Array[(String, @Ui.PropValue)],
    events~ : Array[(String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit)],
    children~ : Array[FlatVNode],
  )
}

///|
priv struct LiveEventSlot {
  ev_name : String
  sub : @JsRuntime.Subscription
  pd_ref : Ref[@Ui.PreventDefault]
  cb_ref : Ref[(@Ui.DomEventPayload) -> Unit]
}

///|
priv struct LiveElemState {
  el : @Dom.Element
  tag : String
  key : String?
  attrs : Map[String, String]
  props : Map[String, @Ui.PropValue]
  mut event_slots : Array[LiveEventSlot]
  mut escape_cb : ((@Ui.DomEventPayload) -> Unit)?
  mut dyn_owner : @Reactive.Owner?
  mut children : Array[LiveDom]
}

///|
priv struct LiveTextState {
  node : @Dom.Node
  mut text : String
  mut dyn_owner : @Reactive.Owner?
}

///|
priv enum LiveDom {
  LText(LiveTextState)
  LElement(LiveElemState)
}

///|
fn live_dom_node(live : LiveDom) -> @Dom.Node {
  match live {
    LText(ts) => ts.node
    LElement(es) => es.el.as_node()
  }
}

///|
fn dispose_opt_owner(owner : @Reactive.Owner?) -> Unit {
  match owner {
    Some(o) => o.dispose()
    None => ()
  }
}

///|
fn bind_dyn_text(
  graph : @Reactive.Graph,
  ts : LiveTextState,
  compute : () -> String,
) -> Unit {
  dispose_opt_owner(ts.dyn_owner)
  let (owner, _) = graph.root(fn() {
    ignore(
      graph.render_effect(fn() {
        let next = compute()
        if ts.text != next {
          ts.text = next
          ts.node.set_text_content(next)
        }
      }),
    )
  })
  ts.dyn_owner = Some(owner)
}

///|
fn flatten_into(node : @Ui.RenderedNode, out : Array[FlatVNode]) -> Unit {
  match node {
    REmpty => ()
    RText(s) => {
      if s == "" {
        return
      }
      let n = out.length()
      if n > 0 {
        match out[n - 1] {
          FText(prev) => {
            out[n - 1] = FText(prev + s)
            return
          }
          _ => ()
        }
      }
      out.push(FText(s))
    }
    RDynText(compute) => out.push(FDynText(compute))
    RFragment(items) =>
      for c in items {
        flatten_into(c, out)
      }
    RElement(
      tag~,
      key~,
      ref_name~,
      attrs~,
      dyn_attrs~,
      props~,
      events~,
      children~,
    ) => {
      let flat_children : Array[FlatVNode] = []
      for c in children {
        flatten_into(c, flat_children)
      }
      out.push(
        FElement(
          tag~,
          key~,
          ref_name~,
          attrs~,
          dyn_attrs~,
          props~,
          events~,
          children=flat_children,
        ),
      )
    }
  }
}

///|
fn flatten_root(node : @Ui.RenderedNode) -> Array[FlatVNode] {
  let out : Array[FlatVNode] = []
  flatten_into(node, out)
  out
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
fn hide_popover_if_open(el : @Dom.Element) -> Unit {
  let is_open = el.matches(":popover-open") catch { _ => false }
  if is_open {
    let el_any = el.as_any()
    if !@JsRuntime.is_nullish(el_any.get_prop("hidePopover")) {
      ignore(
        el_any.call("hidePopover", FixedArray::make(0, @JsRuntime.undefined())),
      )
    }
  }
}

///|
fn show_popover_if_needed(
  el : @Dom.Element,
  attrs : Map[String, String],
) -> Unit {
  if attrs.get("popover") == Some("manual") &&
    attrs.get("data-state") == Some("open") {
    let is_open = el.matches(":popover-open") catch { _ => false }
    let has_open_attr = el.has_attribute("open") catch { _ => false }
    if !is_open && !has_open_attr {
      let el_any = el.as_any()
      if !@JsRuntime.is_nullish(el_any.get_prop("showPopover")) {
        ignore(
          el_any.call(
            "showPopover",
            FixedArray::make(0, @JsRuntime.undefined()),
          ),
        )
      }
    }
  }
}

///|
fn dispose_live(live : LiveDom, remove_from_parent : Bool) -> Unit {
  match live {
    LText(ts) => {
      dispose_opt_owner(ts.dyn_owner)
      ts.dyn_owner = None
      if remove_from_parent {
        match ts.node.parent_node() {
          Some(p) => ignore(p.remove_child(ts.node)) catch { _ => () }
          None => ()
        }
      }
    }
    LElement(es) => {
      dispose_opt_owner(es.dyn_owner)
      es.dyn_owner = None
      for c in es.children {
        dispose_live(c, false)
      }
      es.children = []
      for slot in es.event_slots {
        slot.sub.cancel()
      }
      es.event_slots.clear()
      es.escape_cb = None
      hide_popover_if_open(es.el)
      if remove_from_parent {
        match es.el.parent_node() {
          Some(p) => ignore(p.remove_child(es.el.as_node())) catch { _ => () }
          None => ()
        }
      }
    }
  }
}

///|
fn sync_element_data(
  graph : @Reactive.Graph,
  es : LiveElemState,
  ref_name : String?,
  attrs : Array[(String, String)],
  dyn_attrs : Array[(String, () -> String)],
  props : Array[(String, @Ui.PropValue)],
  events : Array[(String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit)],
  refs : Map[String, @Dom.Element],
  open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)],
  from_hydration : Bool,
) -> Unit {
  dispose_opt_owner(es.dyn_owner)
  es.dyn_owner = None
  match ref_name {
    Some(rname) => refs[rname] = es.el
    None => ()
  }
  // 1. Diff attributes (never clobber unchanged attributes).
  let next_attrs : Map[String, String] = Map([])
  for pair in attrs {
    next_attrs[pair.0] = pair.1
  }
  let dyn_names : Map[String, Bool] = Map([])
  for pair in dyn_attrs {
    dyn_names[pair.0] = true
  }
  let removed_attrs : Array[String] = []
  for k, _ in es.attrs {
    if !next_attrs.contains(k) && !dyn_names.contains(k) {
      removed_attrs.push(k)
    }
  }
  for k in removed_attrs {
    es.el.remove_attribute(k) catch {
      _ => ()
    }
    es.attrs.remove(k)
  }
  for k, v in next_attrs {
    let changed = match es.attrs.get(k) {
      Some(prev_v) => prev_v != v
      None => true
    }
    if changed {
      if from_hydration {
        let cur = es.el.get_attribute(k) catch { _ => None }
        if cur != Some(v) {
          es.el.set_attribute(k, v) catch {
            _ => ()
          }
        }
      } else {
        es.el.set_attribute(k, v) catch {
          _ => ()
        }
      }
      es.attrs[k] = v
    }
  }
  // 1b. Bind fine-grained reactive attributes via per-element render_effect owner.
  if !dyn_attrs.is_empty() {
    let (owner, _) = graph.root(fn() {
      for pair in dyn_attrs {
        let name = pair.0
        let compute = pair.1
        let el = es.el
        let attrs_cache = es.attrs
        ignore(
          graph.render_effect(fn() {
            let val = compute()
            let changed = match attrs_cache.get(name) {
              Some(prev_v) => prev_v != val
              None => true
            }
            if changed {
              let cur = el.get_attribute(name) catch { _ => None }
              if cur != Some(val) {
                el.set_attribute(name, val) catch {
                  _ => ()
                }
              }
              attrs_cache[name] = val
            }
          }),
        )
      }
    })
    es.dyn_owner = Some(owner)
  }
  // 2. Sync DOM properties carefully so <input> focus & selection are never lost.
  let el_any = es.el.as_any()
  let next_props : Map[String, @Ui.PropValue] = Map([])
  for pair in props {
    next_props[pair.0] = pair.1
    match pair.1 {
      Str(s) =>
        if pair.0 == "value" {
          let cur_any = el_any.get_prop("value")
          let cur_str = if @JsRuntime.is_nullish(cur_any) {
            ""
          } else {
            cur_any.to_string()
          }
          if cur_str != s {
            el_any.set_prop_safe("value", @JsRuntime.any(s))
          }
        } else if es.props.get(pair.0) != Some(pair.1) {
          el_any.set_prop_safe(pair.0, @JsRuntime.any(s))
        }
      Bool(b) =>
        if pair.0 == "checked" {
          let cur_any = el_any.get_prop("checked")
          let cur_b : Bool = if @JsRuntime.is_nullish(cur_any) {
            false
          } else {
            cur_any.cast()
          }
          if cur_b != b {
            el_any.set_prop_safe("checked", @JsRuntime.any(b))
          }
        } else if es.props.get(pair.0) != Some(pair.1) {
          el_any.set_prop_safe(pair.0, @JsRuntime.any(b))
        }
      Num(n) =>
        if es.props.get(pair.0) != Some(pair.1) {
          el_any.set_prop_safe(pair.0, @JsRuntime.any(n))
        }
      Bytes(_) => ()
    }
  }
  es.props.clear()
  for k, v in next_props {
    es.props[k] = v
  }
  // 3. Diff element-local event listeners in-place cleanly.
  es.escape_cb = None
  if !(events.is_empty() && es.event_slots.is_empty()) {
    let target = es.el.as_event_target()
    let used : Array[Bool] = Array::make(es.event_slots.length(), false)
    let next_slots : Array[LiveEventSlot] = Array(capacity=events.length())
    for ev_entry in events {
      let ev_name = ev_entry.0
      let pd = ev_entry.1
      let cb = ev_entry.2
      if ev_name == "keydown" && next_attrs.get("popover") == Some("manual") {
        es.escape_cb = Some(cb)
      }
      let mut matched_idx = -1
      for i = 0; i < es.event_slots.length(); i = i + 1 {
        if !used[i] && es.event_slots[i].ev_name == ev_name {
          matched_idx = i
          break
        }
      }
      if matched_idx >= 0 {
        used[matched_idx] = true
        let slot = es.event_slots[matched_idx]
        slot.pd_ref.val = pd
        slot.cb_ref.val = cb
        next_slots.push(slot)
      } else {
        let pd_ref : Ref[@Ui.PreventDefault] = Ref(pd)
        let cb_ref : Ref[(@Ui.DomEventPayload) -> Unit] = Ref(cb)
        let sub = target.on(ev_name, fn(raw_ev) {
          let cur_pd = pd_ref.val
          if cur_pd == Always {
            raw_ev.prevent_default() catch {
              _ => ()
            }
          }
          let payload = extract_event_payload(raw_ev)
          (cb_ref.val)(payload)
          if cur_pd == WhenHandled && payload.is_default_prevented() {
            raw_ev.prevent_default() catch {
              _ => ()
            }
          }
        })
        next_slots.push({ ev_name, sub, pd_ref, cb_ref, })
      }
    }
    for i = 0; i < es.event_slots.length(); i = i + 1 {
      if !used[i] {
        es.event_slots[i].sub.cancel()
      }
    }
    es.event_slots = next_slots
  }
  match es.escape_cb {
    Some(cb) if next_attrs.get("data-state") == Some("open") =>
      open_popovers.push((es.el, cb))
    _ => ()
  }
}

///|
fn create_live_node(
  graph : @Reactive.Graph,
  doc : @Dom.Document,
  fv : FlatVNode,
  in_svg : Bool,
  refs : Map[String, @Dom.Element],
  open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)],
) -> LiveDom {
  match fv {
    FText(s) => {
      let tn = doc.create_text_node(s) catch {
        err => abort("create_text_node failed: " + err.to_string())
      }
      LText({ node: tn.as_node(), text: s, dyn_owner: None, })
    }
    FDynText(compute) => {
      let tn = doc.create_text_node("") catch {
        err => abort("create_text_node failed: " + err.to_string())
      }
      let ts : LiveTextState = {
        node: tn.as_node(),
        text: "",
        dyn_owner: None,
      }
      bind_dyn_text(graph, ts, compute)
      LText(ts)
    }
    FElement(
      tag~,
      key~,
      ref_name~,
      attrs~,
      dyn_attrs~,
      props~,
      events~,
      children~,
    ) => {
      let next_svg = in_svg || tag == "svg"
      let el = if next_svg {
        doc.create_element_ns(SVG_NS, tag) catch {
          err => abort("create_element_ns failed: " + err.to_string())
        }
      } else {
        doc.create_element(tag) catch {
          err => abort("create_element failed: " + err.to_string())
        }
      }
      let es : LiveElemState = {
        el,
        tag,
        key,
        attrs: Map([]),
        props: Map([]),
        event_slots: [],
        escape_cb: None,
        dyn_owner: None,
        children: [],
      }
      sync_element_data(
        graph, es, ref_name, attrs, dyn_attrs, props, events, refs, open_popovers,
        false,
      )
      let child_lives : Array[LiveDom] = Array(capacity=children.length())
      for c in children {
        let cl = create_live_node(graph, doc, c, next_svg, refs, open_popovers)
        ignore(el.append_child(live_dom_node(cl))) catch {
          _ => ()
        }
        child_lives.push(cl)
      }
      es.children = child_lives
      LElement(es)
    }
  }
}

///|
fn sync_connected_popovers(nodes : ArrayView[LiveDom]) -> Unit {
  for n in nodes {
    match n {
      LText(_) => ()
      LElement(es) => {
        show_popover_if_needed(es.el, es.attrs)
        sync_connected_popovers(es.children)
      }
    }
  }
}

///|
fn patch_element(
  graph : @Reactive.Graph,
  doc : @Dom.Document,
  es : LiveElemState,
  fv : FlatVNode,
  in_svg : Bool,
  refs : Map[String, @Dom.Element],
  open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)],
) -> Unit {
  match fv {
    FElement(
      tag~,
      ref_name~,
      attrs~,
      dyn_attrs~,
      props~,
      events~,
      children~,
      ..
    ) => {
      let next_svg = in_svg || tag == "svg"
      sync_element_data(
        graph, es, ref_name, attrs, dyn_attrs, props, events, refs, open_popovers,
        false,
      )
      es.children = reconcile_children(
        graph,
        doc,
        es.el.as_node(),
        es.children,
        children,
        next_svg,
        refs,
        open_popovers,
      )
    }
    FText(_) | FDynText(_) => ()
  }
}

///|
fn reconcile_children(
  graph : @Reactive.Graph,
  doc : @Dom.Document,
  parent : @Dom.Node,
  prev : Array[LiveDom],
  next : Array[FlatVNode],
  in_svg : Bool,
  refs : Map[String, @Dom.Element],
  open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)],
) -> Array[LiveDom] {
  let prev_len = prev.length()
  let used : Array[Bool] = Array::make(prev_len, false)
  let keyed_prev : Map[String, Int32] = Map([])
  for i, p in prev {
    match p {
      LElement(es) =>
        match es.key {
          Some(k) => keyed_prev[es.tag + "\u{0}" + k] = i
          None => ()
        }
      LText(_) => ()
    }
  }
  let next_live : Array[LiveDom] = Array(capacity=next.length())
  for i, fv in next {
    match fv {
      FElement(tag~, key=Some(k), ..) => {
        let lookup = tag + "\u{0}" + k
        match keyed_prev.get(lookup) {
          Some(pidx) if !used[pidx] =>
            match prev[pidx] {
              LElement(es) => {
                used[pidx] = true
                patch_element(graph, doc, es, fv, in_svg, refs, open_popovers)
                next_live.push(LElement(es))
              }
              LText(_) =>
                next_live.push(
                  create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
                )
            }
          _ =>
            next_live.push(
              create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
            )
        }
      }
      FElement(tag~, key=None, ..) =>
        if i < prev_len && !used[i] {
          match prev[i] {
            LElement(es) if es.tag == tag && es.key is None => {
              used[i] = true
              patch_element(graph, doc, es, fv, in_svg, refs, open_popovers)
              next_live.push(LElement(es))
            }
            _ =>
              next_live.push(
                create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
              )
          }
        } else {
          next_live.push(
            create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
          )
        }
      FText(s) =>
        if i < prev_len && !used[i] {
          match prev[i] {
            LText(ts) => {
              used[i] = true
              dispose_opt_owner(ts.dyn_owner)
              ts.dyn_owner = None
              if ts.text != s {
                ts.text = s
                ts.node.set_text_content(s)
              }
              next_live.push(LText(ts))
            }
            LElement(_) =>
              next_live.push(
                create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
              )
          }
        } else {
          next_live.push(
            create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
          )
        }
      FDynText(compute) =>
        if i < prev_len && !used[i] {
          match prev[i] {
            LText(ts) => {
              used[i] = true
              bind_dyn_text(graph, ts, compute)
              next_live.push(LText(ts))
            }
            LElement(_) =>
              next_live.push(
                create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
              )
          }
        } else {
          next_live.push(
            create_live_node(graph, doc, fv, in_svg, refs, open_popovers),
          )
        }
    }
  }
  // Remove all unused old nodes first (cancelling listeners & hiding popovers).
  for i, p in prev {
    if !used[i] {
      dispose_live(p, true)
    }
  }
  // Sync DOM order backwards, never touching already-in-place nodes so focus is preserved.
  let mut next_sib : @Dom.Node? = None
  let mut j = next_live.length() - 1
  while j >= 0 {
    let dom_n = live_dom_node(next_live[j])
    let already_in_place = match
      (dom_n.parent_node(), dom_n.next_sibling(), next_sib) {
      (Some(p), Some(actual_next), Some(expected_next)) =>
        (p.is_same_node(parent) && actual_next.is_same_node(expected_next)) catch {
          _ => false
        }
      (Some(p), None, None) => p.is_same_node(parent) catch { _ => false }
      _ => false
    }
    if !already_in_place {
      match next_sib {
        Some(sib) => ignore(parent.insert_before(dom_n, sib)) catch { _ => () }
        None => ignore(parent.append_child(dom_n)) catch { _ => () }
      }
    }
    next_sib = Some(dom_n)
    j -= 1
  }
  next_live
}

///|
fn is_whitespace_text(n : @Dom.Node) -> Bool {
  if n.node_type() != 3 {
    return false
  }
  match n.text_content() {
    Some(s) => s.trim().to_owned() == ""
    None => true
  }
}

///|
fn hydrate_children(
  graph : @Reactive.Graph,
  doc : @Dom.Document,
  parent : @Dom.Node,
  expected : Array[FlatVNode],
  in_svg : Bool,
  refs : Map[String, @Dom.Element],
  open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)],
) -> Array[LiveDom] {
  let result : Array[LiveDom] = Array(capacity=expected.length())
  let mut cursor : @Dom.Node? = parent.first_child()
  for fv in expected {
    match fv {
      FElement(
        tag~,
        key~,
        ref_name~,
        attrs~,
        dyn_attrs~,
        props~,
        events~,
        children~,
      ) => {
        // Skip indentation/newline whitespace text nodes between SSR elements.
        while true {
          match cursor {
            Some(c) if is_whitespace_text(c) => {
              let next_c = c.next_sibling()
              ignore(parent.remove_child(c)) catch {
                _ => ()
              }
              cursor = next_c
            }
            _ => break
          }
        }
        let next_svg = in_svg || tag == "svg"
        let adopted : LiveDom? = match cursor {
          Some(c) if c.node_type() == 1 => {
            let el : @Dom.Element = c.as_any().cast()
            if el.tag_name().to_lower() == tag.to_lower() {
              cursor = c.next_sibling()
              let es : LiveElemState = {
                el,
                tag,
                key,
                attrs: Map([]),
                props: Map([]),
                event_slots: [],
                escape_cb: None,
                dyn_owner: None,
                children: [],
              }
              sync_element_data(
                graph, es, ref_name, attrs, dyn_attrs, props, events, refs, open_popovers,
                true,
              )
              es.children = hydrate_children(
                graph,
                doc,
                el.as_node(),
                children,
                next_svg,
                refs,
                open_popovers,
              )
              Some(LElement(es))
            } else {
              None
            }
          }
          _ => None
        }
        match adopted {
          Some(live) => result.push(live)
          None => {
            let created = create_live_node(
              graph, doc, fv, in_svg, refs, open_popovers,
            )
            match cursor {
              Some(c) =>
                ignore(parent.insert_before(live_dom_node(created), c)) catch {
                  _ => ()
                }
              None =>
                ignore(parent.append_child(live_dom_node(created))) catch {
                  _ => ()
                }
            }
            result.push(created)
          }
        }
      }
      FText(s) => {
        let adopted : LiveDom? = match cursor {
          Some(c) if c.node_type() == 3 => {
            cursor = c.next_sibling()
            let cur = c.text_content().unwrap_or("")
            if cur != s {
              c.set_text_content(s)
            }
            Some(LText({ node: c, text: s, dyn_owner: None, }))
          }
          _ => None
        }
        match adopted {
          Some(live) => result.push(live)
          None => {
            let created = create_live_node(
              graph, doc, fv, in_svg, refs, open_popovers,
            )
            match cursor {
              Some(c) =>
                ignore(parent.insert_before(live_dom_node(created), c)) catch {
                  _ => ()
                }
              None =>
                ignore(parent.append_child(live_dom_node(created))) catch {
                  _ => ()
                }
            }
            result.push(created)
          }
        }
      }
      FDynText(compute) => {
        let adopted : LiveDom? = match cursor {
          Some(c) if c.node_type() == 3 => {
            cursor = c.next_sibling()
            let cur = c.text_content().unwrap_or("")
            let ts : LiveTextState = { node: c, text: cur, dyn_owner: None, }
            bind_dyn_text(graph, ts, compute)
            Some(LText(ts))
          }
          _ => None
        }
        match adopted {
          Some(live) => result.push(live)
          None => {
            let created = create_live_node(
              graph, doc, fv, in_svg, refs, open_popovers,
            )
            match cursor {
              Some(c) =>
                ignore(parent.insert_before(live_dom_node(created), c)) catch {
                  _ => ()
                }
              None =>
                ignore(parent.append_child(live_dom_node(created))) catch {
                  _ => ()
                }
            }
            result.push(created)
          }
        }
      }
    }
  }
  // Remove any trailing unexpected DOM nodes left in SSR container.
  while true {
    match cursor {
      Some(extra) => {
        let next_c = extra.next_sibling()
        ignore(parent.remove_child(extra)) catch {
          _ => ()
        }
        cursor = next_c
      }
      None => break
    }
  }
  result
}

///|
fn same_origin_router_path(href : String) -> String? {
  if href == "" || href.has_prefix("#") {
    return None
  }
  if href.has_prefix("/") && !href.has_prefix("//") {
    return Some(href)
  }
  if href.has_prefix("http://") || href.has_prefix("https://") {
    try {
      let origin = @Window.location().origin()
      if href == origin {
        return Some("/")
      }
      if href.has_prefix(origin + "/") {
        return Some(href[origin.length():].to_owned())
      }
    } catch {
      _ => ()
    }
  }
  None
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
/// When `hydrate` is `true` and `container` already contains SSR markup, existing DOM nodes are adopted in place.
/// `restore` controls history state restore (`#11209`, defaults to `true`).
pub fn[Props, Model, Msg] mount_in_element(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  hydrated_state? : Json,
  hydrate~ : Bool = false,
  intercept_links~ : Bool = true,
  restore~ : Bool = true,
) -> MountedDomRoot[Model, Msg] {
  let rt = @Ui.RuntimeContext::new(
    initial_url=current_browser_url(),
    hydrated_state?,
    restore~,
  )
  let refs : Map[String, @Dom.Element] = Map([])
  let live_children : Ref[Array[LiveDom]] = Ref([])
  let open_popovers : Array[(@Dom.Element, (@Ui.DomEventPayload) -> Unit)] = []
  let did_initial_mount = Ref(false)
  let flushing = Ref(false)
  let needs_reflush = Ref(false)
  let graph = rt.graph()
  let tree = @Ui.MountedTree::mount(comp, props, rt)
  let flush_dom = () => {
    if flushing.val {
      needs_reflush.val = true
      return
    }
    flushing.val = true
    while true {
      needs_reflush.val = false
      refs.clear()
      open_popovers.clear()
      let flat = flatten_root(tree.render())
      if !did_initial_mount.val {
        did_initial_mount.val = true
        let has_existing = container.first_child() is Some(_)
        if hydrate && has_existing {
          live_children.val = hydrate_children(
            graph,
            doc,
            container.as_node(),
            flat,
            false,
            refs,
            open_popovers,
          )
        } else {
          // Clear any fallback placeholder nodes on a fresh non-hydrated mount.
          while true {
            match container.first_child() {
              Some(ch) =>
                ignore(container.remove_child(ch)) catch {
                  _ => break
                }
              None => break
            }
          }
          live_children.val = reconcile_children(
            graph,
            doc,
            container.as_node(),
            [],
            flat,
            false,
            refs,
            open_popovers,
          )
        }
      } else {
        live_children.val = reconcile_children(
          graph,
          doc,
          container.as_node(),
          live_children.val,
          flat,
          false,
          refs,
          open_popovers,
        )
      }
      sync_connected_popovers(live_children.val)
      if !needs_reflush.val {
        break
      }
    }
    flushing.val = false
  }
  rt.set_host_effect_handler(fn(kind, target, arg) {
    match kind {
      "focus" =>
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
      "blur" =>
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
      "measure" =>
        match refs.get(target) {
          Some(el) =>
            try {
              let r : @Geometry.DOMRect = el.get_bounding_client_rect()
              "\{r.x()},\{r.y()},\{r.width()},\{r.height()}"
            } catch {
              _ => "none"
            }
          None => "none"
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
  let extra_subs : Array[@JsRuntime.Subscription] = []
  // 1. Browser History popstate listener.
  try {
    let win = @Window.window()
    let et : @Event.EventTarget = @JsRuntime.any(win).cast()
    extra_subs.push(
      et.on("popstate", fn(_) { rt.notify_url(current_browser_url()) }),
    )
  } catch {
    _ => ()
  }
  // 2. Document-level Escape key routing for open top-layer popovers when focus is outside the dialog.
  let doc_et : @Event.EventTarget = doc.as_any().cast()
  // 2b. Flush persisted queries when the document becomes hidden (`#11212`).
  extra_subs.push(
    doc_et.on("visibilitychange", fn(_) {
      let state_any = doc.as_any().get_prop("visibilityState")
      let is_hidden = !@JsRuntime.is_nullish(state_any) &&
        state_any.to_string() == "hidden"
      rt.set_visible(!is_hidden)
    }),
  )
  extra_subs.push(
    doc_et.on("keydown", fn(raw_ev) {
      if open_popovers.is_empty() {
        return
      }
      let payload = extract_event_payload(raw_ev)
      if payload.key() != "Escape" {
        return
      }
      let (top_el, cb) = open_popovers[open_popovers.length() - 1]
      let already_inside = match raw_ev.target() {
        Some(t) => {
          let tn : @Dom.Node = @JsRuntime.any(t).cast()
          top_el.contains(tn) catch {
            _ => false
          }
        }
        None => false
      }
      if !already_inside {
        raw_ev.prevent_default() catch {
          _ => ()
        }
        cb(payload)
      }
    }),
  )
  // 3. Same-origin <a href="..."> click interception for BrowserRouter.
  if intercept_links {
    extra_subs.push(
      container
      .as_event_target()
      .on("click", fn(raw_ev) {
        let ev_any = @JsRuntime.any(raw_ev)
        let prevented : Bool = if @JsRuntime.is_nullish(
            ev_any.get_prop("defaultPrevented"),
          ) {
          false
        } else {
          ev_any.get_prop("defaultPrevented").cast()
        }
        if prevented {
          return
        }
        let btn_any = ev_any.get_prop("button")
        let btn : Int32 = if @JsRuntime.is_nullish(btn_any) {
          0
        } else {
          btn_any.cast()
        }
        if btn != 0 {
          return
        }
        for mod_key in ["metaKey", "ctrlKey", "shiftKey", "altKey"] {
          let m_any = ev_any.get_prop(mod_key)
          if !@JsRuntime.is_nullish(m_any) {
            let pressed : Bool = m_any.cast()
            if pressed {
              return
            }
          }
        }
        let target_el : @Dom.Element? = match raw_ev.target() {
          Some(t) => {
            let tn : @Dom.Node = @JsRuntime.any(t).cast()
            if tn.node_type() == 1 {
              Some(tn.as_any().cast())
            } else {
              match tn.parent_node() {
                Some(pn) if pn.node_type() == 1 => Some(pn.as_any().cast())
                _ => None
              }
            }
          }
          None => None
        }
        match target_el {
          Some(el) => {
            let anchor = el.closest("a[href]") catch { _ => None }
            match anchor {
              Some(a) => {
                let has_download = a.has_attribute("download") catch {
                  _ => false
                }
                let has_no_router = a.has_attribute("data-no-router") catch {
                  _ => false
                }
                let target_attr = a.get_attribute("target") catch { _ => None }
                if has_download ||
                  has_no_router ||
                  target_attr == Some("_blank") {
                  return
                }
                let href = (a.get_attribute("href") catch { _ => None }).unwrap_or(
                  "",
                )
                match same_origin_router_path(href) {
                  Some(next_path) => {
                    raw_ev.prevent_default() catch {
                      _ => ()
                    }
                    @Window.history().push_state(
                      @JsRuntime.undefined(),
                      "",
                      url=next_path,
                    ) catch {
                      _ => ()
                    }
                    rt.notify_url(next_path)
                  }
                  None => ()
                }
              }
              None => ()
            }
          }
          None => ()
        }
      }),
    )
  }
  rt.set_on_dirty(flush_dom)
  flush_dom()
  {
    tree,
    dispose_all: () => {
      for s in extra_subs {
        s.cancel()
      }
      extra_subs.clear()
      for live in live_children.val {
        dispose_live(live, true)
      }
      live_children.val = []
      open_popovers.clear()
      refs.clear()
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
  intercept_links~ : Bool = true,
  restore~ : Bool = true,
) -> MountedDomRoot[Model, Msg] raise UiHtmlMountError {
  let el = doc.get_element_by_id(id) catch {
    err => raise DomOperationFailed(err.to_string())
  }
  match el {
    Some(container) =>
      mount_in_element(
        doc,
        container,
        comp,
        props,
        hydrate=false,
        intercept_links~,
        restore~,
      )
    None => raise ElementNotFound(id)
  }
}

///|
/// Hydrate `comp` into the DOM element with `id` using the SSR JSON payload in `script_id`,
/// adopting existing SSR DOM nodes in place with zero client refetches for hydrated `"~query"` entries.
pub fn[Props, Model, Msg] hydrate_by_id(
  doc : @Dom.Document,
  id : String,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  script_id~ : String = @UiHtml.HYDRATION_SCRIPT_ID,
  intercept_links~ : Bool = true,
  restore~ : Bool = true,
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
      mount_in_element(
        doc,
        container,
        comp,
        props,
        hydrated_state=state,
        hydrate=true,
        intercept_links~,
        restore~,
      )
    None =>
      mount_in_element(
        doc,
        container,
        comp,
        props,
        hydrate=true,
        intercept_links~,
        restore~,
      )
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
  intercept_links~ : Bool = true,
  restore~ : Bool = true,
) -> MountedDomRoot[Model, Msg] raise UiHtmlMountError {
  hydrate_by_id(doc, id, comp, props, script_id~, intercept_links~, restore~)
}
