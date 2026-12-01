/// - **Overlay**: builder-values — Strongly-typed view AST nodes, fluent `ViewBuilder`, `ViewCtx`, `ElemRef`, and event payloads.

///|
/// Typed handle identifying a rendered element slot (`Renderer.Ref`).
pub struct ElemRef[N] {
  priv name : String
  priv phantom : N?
}

///|
/// Create an element reference slot (`elem_ref("title-input")`).
pub fn[N] elem_ref(name : String) -> ElemRef[N] {
  { name, phantom: None, }
}

///|
/// Scope an element reference to a list item key.
pub fn[N] ElemRef::at(self : ElemRef[N], key : String) -> ElemRef[N] {
  { name: self.name + "[" + key + "]", phantom: self.phantom, }
}

///|
/// Return the string name of this `ElemRef`.
pub fn[N] ElemRef::name(self : ElemRef[N]) -> String {
  let _ = self.phantom
  self.name
}

///|
/// Controls whether a view event calls `preventDefault()`.
#derive(Eq, Debug)
pub(all) enum PreventDefault {
  Never
  WhenHandled
  Always
}

///|
pub impl Show for PreventDefault with fn output(self, logger) {
  let label = match self {
    Never => "Never"
    WhenHandled => "WhenHandled"
    Always => "Always"
  }
  logger.write_string(label)
}

///|
/// Host-neutral event payload delivered to DOM and `TestHost` event handlers.
pub struct DomEventPayload {
  priv value_str : String
  priv checked_flag : Bool
  priv key_str : String
  priv mut default_prevented : Bool
}

///|
/// Construct a `DomEventPayload` (used by `UiDom` and `UiTesting`).
pub fn DomEventPayload::make(
  value~ : String = "",
  checked~ : Bool = false,
  key~ : String = "",
) -> DomEventPayload {
  {
    value_str: value,
    checked_flag: checked,
    key_str: key,
    default_prevented: false,
  }
}

///|
/// Read the element's string value from an `input` / `change` event.
pub fn DomEventPayload::value(self : DomEventPayload) -> String {
  self.value_str
}

///|
/// Read the element's boolean checked state from a checkbox/switch event.
pub fn DomEventPayload::checked(self : DomEventPayload) -> Bool {
  self.checked_flag
}

///|
/// Read the pressed key string from a keyboard event.
pub fn DomEventPayload::key(self : DomEventPayload) -> String {
  self.key_str
}

///|
/// Mark default browser action as prevented on this payload.
pub fn DomEventPayload::mark_default_prevented(self : DomEventPayload) -> Unit {
  self.default_prevented = true
}

///|
/// Return whether `preventDefault()` was triggered for this event.
pub fn DomEventPayload::is_default_prevented(self : DomEventPayload) -> Bool {
  self.default_prevented
}

///|
/// Property value attached to a rendered element (e.g. `input.value`, `checkbox.checked`).
#derive(Eq, Debug)
pub(all) enum PropValue {
  Str(String)
  Bool(Bool)
  Num(Double)
}

///|
/// Event binding attached to a `VNode` element.
pub struct EventBinding[Msg] {
  event : String
  prevent_default : PreventDefault
  handler : (DomEventPayload) -> Msg?
}

///|
/// Scoped keep-alive policy isolating offscreen child caching and eviction from sibling scopes.
pub struct KeepAliveScope {
  priv id : Int32
  priv name : String
  priv alive_fn : (String) -> Bool
}

///|
/// Create a `KeepAliveScope` with an optional `alive(key) -> Bool` eviction predicate.
pub fn KeepAliveScope::make(
  name : String,
  alive~ : (String) -> Bool = fn(_) { true },
) -> KeepAliveScope {
  { id: alloc_id(), name, alive_fn: alive, }
}

///|
/// Return the descriptive name of this `KeepAliveScope`.
pub fn KeepAliveScope::name(self : KeepAliveScope) -> String {
  self.name
}

///|
/// Type-erased child component mount descriptor stored inside a parent `VNode`.
pub struct ChildMount[Msg] {
  comp_name : String
  key : String
  keep_alive : Bool
  keep_alive_scope : Int32?
  props_dyn : Dyn
  mount_fn : (Dyn, (Dyn) -> Unit, RuntimeContext) -> ChildInstance
  on_emit : (Dyn) -> Msg?
}

///|
/// Host-neutral rendered virtual node tree.
pub enum VNode[Msg] {
  Empty
  Text(String)
  DynText(() -> String)
  Fragment(Array[VNode[Msg]])
  Element(
    tag~ : String,
    key~ : String?,
    ref_name~ : String?,
    attrs~ : Array[(String, String)],
    dyn_attrs~ : Array[(String, () -> String)],
    props~ : Array[(String, PropValue)],
    events~ : Array[EventBinding[Msg]],
    children~ : Array[VNode[Msg]],
  )
  Child(ChildMount[Msg])
}

///|
/// Typed view node emitting messages of type `Msg` with child capability requirements `R`.
pub struct ViewNode[Msg, R] {
  priv raw : VNode[Msg]
  priv phantom : R?
}

///|
/// Extract the underlying host-neutral `VNode[Msg]` (used by `UiHtml`, `UiTesting`, and `UiDom`).
pub fn[Msg, R] ViewNode::to_vnode(self : ViewNode[Msg, R]) -> VNode[Msg] {
  let _ = self.phantom
  self.raw
}

///|
/// Wrap a raw `VNode[Msg]` into a typed `ViewNode[Msg, R]`.
pub fn[Msg, R] ViewNode::from_vnode(raw : VNode[Msg]) -> ViewNode[Msg, R] {
  { raw, phantom: None, }
}

///|
/// Construct an empty view node.
pub fn[Msg, R] ViewNode::empty() -> ViewNode[Msg, R] {
  { raw: Empty, phantom: None, }
}

///|
/// Construct a text view node.
pub fn[Msg, R] ViewNode::text(content : String) -> ViewNode[Msg, R] {
  { raw: Text(content), phantom: None, }
}

///|
/// Construct a fragment grouping multiple sibling `ViewNode`s without an extra wrapper tag.
pub fn[Msg, R] ViewNode::fragment(
  nodes : ArrayView[ViewNode[Msg, R]],
) -> ViewNode[Msg, R] {
  let out : Array[VNode[Msg]] = Array(capacity=nodes.length())
  for n in nodes {
    out.push(n.raw)
  }
  { raw: Fragment(out), phantom: None, }
}

///|
/// Widen a requirement-free `ViewNode[Msg, NoEnv]` into `ViewNode[Msg, R]`.
pub fn[Msg, R] ViewNode::relax(self : ViewNode[Msg, NoEnv]) -> ViewNode[Msg, R] {
  let _ = self.phantom
  { raw: self.raw, phantom: None, }
}

///|
fn[A, B] map_vnode(node : VNode[A], f : (A) -> B) -> VNode[B] {
  match node {
    Empty => Empty
    Text(s) => Text(s)
    DynText(g) => DynText(g)
    Fragment(items) => Fragment(items.map(fn(n) { map_vnode(n, f) }))
    Element(
      tag~,
      key~,
      ref_name~,
      attrs~,
      dyn_attrs~,
      props~,
      events~,
      children~,
    ) => {
      let mapped_events = events.map(fn(ev) {
        let h = ev.handler
        {
          event: ev.event,
          prevent_default: ev.prevent_default,
          handler: fn(p) {
            match h(p) {
              Some(a) => Some(f(a))
              None => None
            }
          },
        }
      })
      let mapped_children = children.map(fn(c) { map_vnode(c, f) })
      Element(
        tag~,
        key~,
        ref_name~,
        attrs~,
        dyn_attrs~,
        props~,
        events=mapped_events,
        children=mapped_children,
      )
    }
    Child(cm) => {
      let prev_emit = cm.on_emit
      Child({
        comp_name: cm.comp_name,
        key: cm.key,
        keep_alive: cm.keep_alive,
        keep_alive_scope: cm.keep_alive_scope,
        props_dyn: cm.props_dyn,
        mount_fn: cm.mount_fn,
        on_emit: fn(d) {
          match prev_emit(d) {
            Some(a) => Some(f(a))
            None => None
          }
        },
      })
    }
  }
}

///|
/// Transform all emitted messages in this view tree via `f`.
pub fn[A, B, R] ViewNode::map(
  self : ViewNode[A, R],
  f : (A) -> B,
) -> ViewNode[B, R] {
  { raw: map_vnode(self.raw, f), phantom: self.phantom, }
}

///|
fn collect_vnode_text(node : VNode[Unit], buf : StringBuilder) -> Unit {
  match node {
    Empty => ()
    Text(s) => buf.write_string(s)
    DynText(g) => buf.write_string(g())
    Fragment(items) =>
      for c in items {
        collect_vnode_text(c, buf)
      }
    Element(children~, ..) =>
      for c in children {
        collect_vnode_text(c, buf)
      }
    Child(_) => ()
  }
}

///|
/// Extract concatenated static/dynamic text content from a `ViewNode[Msg, R]`.
pub fn[Msg, R] ViewNode::text_of(self : ViewNode[Msg, R]) -> String {
  let buf = StringBuilder()
  collect_vnode_text(map_vnode(self.raw, fn(_) { () }), buf)
  buf.to_string()
}

///|
/// Fluent element builder producing a `ViewNode[Msg, R]`.
pub struct ViewBuilder[Msg, R] {
  priv tag : String
  priv mut key_opt : String?
  priv mut ref_opt : String?
  priv attrs : Array[(String, String)]
  priv dyn_attrs : Array[(String, () -> String)]
  priv props : Array[(String, PropValue)]
  priv events : Array[EventBinding[Msg]]
  priv phantom : R?
}

///|
/// Create a new `ViewBuilder` for the given element `tag`.
pub fn[Msg, R] ViewBuilder::make(tag : String) -> ViewBuilder[Msg, R] {
  {
    tag,
    key_opt: None,
    ref_opt: None,
    attrs: [],
    dyn_attrs: [],
    props: [],
    events: [],
    phantom: None,
  }
}

///|
/// Set or overwrite a string attribute on the element.
pub fn[Msg, R] ViewBuilder::attr(
  self : ViewBuilder[Msg, R],
  name : String,
  value : String,
) -> ViewBuilder[Msg, R] {
  for i, pair in self.attrs {
    if pair.0 == name {
      self.attrs[i] = (name, value)
      return self
    }
  }
  self.attrs.push((name, value))
  self
}

///|
/// Bind a reactive fine-grained attribute evaluated inside a `render_effect` on `UiDom`
/// (bypassing full VDOM re-renders) and evaluated once during SSR and `TestHost` renders.
pub fn[Msg, R] ViewBuilder::dyn_attr(
  self : ViewBuilder[Msg, R],
  name : String,
  compute : () -> String,
) -> ViewBuilder[Msg, R] {
  for i, pair in self.dyn_attrs {
    if pair.0 == name {
      self.dyn_attrs[i] = (name, compute)
      return self
    }
  }
  self.dyn_attrs.push((name, compute))
  self
}

///|
/// Conditionally set (`""`) or remove a boolean HTML attribute.
pub fn[Msg, R] ViewBuilder::bool_attr(
  self : ViewBuilder[Msg, R],
  name : String,
  present : Bool,
) -> ViewBuilder[Msg, R] {
  if present {
    self.attr(name, "")
  } else {
    let kept : Array[(String, String)] = []
    for pair in self.attrs {
      if pair.0 != name {
        kept.push(pair)
      }
    }
    self.attrs.clear()
    for pair in kept {
      self.attrs.push(pair)
    }
    self
  }
}

///|
/// Set a string property on the rendered element (e.g. `value`).
pub fn[Msg, R] ViewBuilder::prop_str(
  self : ViewBuilder[Msg, R],
  name : String,
  value : String,
) -> ViewBuilder[Msg, R] {
  for i, pair in self.props {
    if pair.0 == name {
      self.props[i] = (name, Str(value))
      return self
    }
  }
  self.props.push((name, Str(value)))
  self
}

///|
/// Set a boolean property on the rendered element (e.g. `checked`).
pub fn[Msg, R] ViewBuilder::prop_bool(
  self : ViewBuilder[Msg, R],
  name : String,
  value : Bool,
) -> ViewBuilder[Msg, R] {
  for i, pair in self.props {
    if pair.0 == name {
      self.props[i] = (name, Bool(value))
      return self
    }
  }
  self.props.push((name, Bool(value)))
  self
}

///|
/// Set a numeric property on the rendered element.
pub fn[Msg, R] ViewBuilder::prop_num(
  self : ViewBuilder[Msg, R],
  name : String,
  value : Double,
) -> ViewBuilder[Msg, R] {
  for i, pair in self.props {
    if pair.0 == name {
      self.props[i] = (name, Num(value))
      return self
    }
  }
  self.props.push((name, Num(value)))
  self
}

///|
/// Set multiple string properties on the rendered element in a single call (`ElementBuilder.props`).
pub fn[Msg, R] ViewBuilder::props_str(
  self : ViewBuilder[Msg, R],
  props : ArrayView[(String, String)],
) -> ViewBuilder[Msg, R] {
  let mut b = self
  for pair in props {
    b = b.prop_str(pair.0, pair.1)
  }
  b
}

///|
/// Set multiple string attributes on the rendered element in a single call (`ElementBuilder.attrs`).
pub fn[Msg, R] ViewBuilder::attrs(
  self : ViewBuilder[Msg, R],
  attrs : ArrayView[(String, String)],
) -> ViewBuilder[Msg, R] {
  let mut b = self
  for pair in attrs {
    b = b.attr(pair.0, pair.1)
  }
  b
}

///|
/// Set the `id` attribute.
pub fn[Msg, R] ViewBuilder::id(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("id", value)
}

///|
/// Set the `class` attribute.
pub fn[Msg, R] ViewBuilder::class_name(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("class", value)
}

///|
/// Set the inline `style` attribute.
pub fn[Msg, R] ViewBuilder::style(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.attr("style", value)
}

///|
/// Set the reconciliation `key` on this element.
pub fn[Msg, R] ViewBuilder::key(
  self : ViewBuilder[Msg, R],
  value : String,
) -> ViewBuilder[Msg, R] {
  self.key_opt = Some(value)
  self
}

///|
/// Attach an `ElemRef[N]` handle to this element.
pub fn[Msg, R, N] ViewBuilder::ref_(
  self : ViewBuilder[Msg, R],
  target : ElemRef[N],
) -> ViewBuilder[Msg, R] {
  self.ref_opt = Some(target.name())
  self
}

///|
/// Attach a fixed-message event handler.
pub fn[Msg, R] ViewBuilder::on(
  self : ViewBuilder[Msg, R],
  event : String,
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  self.events.push({
    event,
    prevent_default: Never,
    handler: fn(_) { Some(msg) },
  })
  self
}

///|
/// Dispatch `msg` on `click`.
pub fn[Msg, R] ViewBuilder::on_click(
  self : ViewBuilder[Msg, R],
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  self.on("click", msg)
}

///|
/// Dispatch `f(value)` on every `input` event.
pub fn[Msg, R] ViewBuilder::on_input(
  self : ViewBuilder[Msg, R],
  f : (String) -> Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("input", fn(p) { Some(f(p.value())) })
}

///|
/// Dispatch `f(checked)` on `change` for checkboxes and switches.
pub fn[Msg, R] ViewBuilder::on_checked(
  self : ViewBuilder[Msg, R],
  f : (Bool) -> Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("change", fn(p) { Some(f(p.checked())) })
}

///|
/// Dispatch `f(key)` on `keydown`; return `None` to ignore a key.
pub fn[Msg, R] ViewBuilder::on_key_down(
  self : ViewBuilder[Msg, R],
  f : (String) -> Msg?,
  prevent_default~ : Bool = false,
) -> ViewBuilder[Msg, R] {
  self.on_ex(
    "keydown",
    fn(p) { f(p.key()) },
    prevent_default=if prevent_default { WhenHandled } else { Never },
  )
}

///|
/// Dispatch `msg` on form `submit`, always calling `preventDefault()`.
pub fn[Msg, R] ViewBuilder::on_submit(
  self : ViewBuilder[Msg, R],
  msg : Msg,
) -> ViewBuilder[Msg, R] {
  self.on_ex("submit", fn(_) { Some(msg) }, prevent_default=Always)
}

///|
/// Attach a dynamic event handler with explicit `PreventDefault` policy.
pub fn[Msg, R] ViewBuilder::on_ex(
  self : ViewBuilder[Msg, R],
  event : String,
  handler : (DomEventPayload) -> Msg?,
  prevent_default~ : PreventDefault = Never,
) -> ViewBuilder[Msg, R] {
  self.events.push({ event, prevent_default, handler, })
  self
}

///|
/// Attach a dynamic event handler with boolean `prevent_default`.
pub fn[Msg, R] ViewBuilder::on_with(
  self : ViewBuilder[Msg, R],
  event : String,
  handler : (DomEventPayload) -> Msg?,
  prevent_default~ : Bool = false,
) -> ViewBuilder[Msg, R] {
  self.on_ex(
    event,
    handler,
    prevent_default=if prevent_default { WhenHandled } else { Never },
  )
}

///|
/// Finalize this element with zero children.
pub fn[Msg, R] ViewBuilder::to_node(
  self : ViewBuilder[Msg, R],
) -> ViewNode[Msg, R] {
  {
    raw: Element(
      tag=self.tag,
      key=self.key_opt,
      ref_name=self.ref_opt,
      attrs=self.attrs,
      dyn_attrs=self.dyn_attrs,
      props=self.props,
      events=self.events,
      children=[],
    ),
    phantom: self.phantom,
  }
}

///|
/// Finalize this element with a single text child.
pub fn[Msg, R] ViewBuilder::text_child(
  self : ViewBuilder[Msg, R],
  content : String,
) -> ViewNode[Msg, R] {
  {
    raw: Element(
      tag=self.tag,
      key=self.key_opt,
      ref_name=self.ref_opt,
      attrs=self.attrs,
      dyn_attrs=self.dyn_attrs,
      props=self.props,
      events=self.events,
      children=[Text(content)],
    ),
    phantom: self.phantom,
  }
}

///|
/// Finalize this element with a reactive fine-grained text child.
pub fn[Msg, R] ViewBuilder::dyn_text_child(
  self : ViewBuilder[Msg, R],
  compute : () -> String,
) -> ViewNode[Msg, R] {
  {
    raw: Element(
      tag=self.tag,
      key=self.key_opt,
      ref_name=self.ref_opt,
      attrs=self.attrs,
      dyn_attrs=self.dyn_attrs,
      props=self.props,
      events=self.events,
      children=[DynText(compute)],
    ),
    phantom: self.phantom,
  }
}

///|
/// Finalize this element with child `ViewNode`s.
pub fn[Msg, R] ViewBuilder::children(
  self : ViewBuilder[Msg, R],
  nodes : ArrayView[ViewNode[Msg, R]],
) -> ViewNode[Msg, R] {
  let out : Array[VNode[Msg]] = Array(capacity=nodes.length())
  for n in nodes {
    out.push(n.raw)
  }
  {
    raw: Element(
      tag=self.tag,
      key=self.key_opt,
      ref_name=self.ref_opt,
      attrs=self.attrs,
      dyn_attrs=self.dyn_attrs,
      props=self.props,
      events=self.events,
      children=out,
    ),
    phantom: self.phantom,
  }
}

///|
/// View helper context (`h`) passed to a component's `view` callback.
pub struct ViewCtx[Props] {
  priv props_val : Props
  priv instance_path : String
  priv keep_alive_mode : Bool
  priv keep_alive_scope_id : Int32?
  priv queries_map : Map[String, Dyn]
  priv running_cmds : Map[String, Bool]
  priv signal_reads : Array[() -> Unit]
  priv shared_env : Map[Int32, SharedProviderEntry]
  priv evictors : Array[(String) -> Bool]
  priv scoped_evictors : Map[Int32, (String) -> Bool]
}

///|
/// Create a standalone `ViewCtx` with `props` (for pure view helpers and tests).
pub fn[Props] ViewCtx::make(props : Props) -> ViewCtx[Props] {
  {
    props_val: props,
    instance_path: "root",
    keep_alive_mode: false,
    keep_alive_scope_id: None,
    queries_map: Map([]),
    running_cmds: Map([]),
    signal_reads: [],
    shared_env: Map([]),
    evictors: [],
    scoped_evictors: Map([]),
  }
}

///|
/// Read the component's current `Props`.
pub fn[Props] ViewCtx::props(self : ViewCtx[Props]) -> Props {
  self.props_val
}

///|
/// Return a deterministic DOM id scoped to the current component instance.
pub fn[Props] ViewCtx::id(
  self : ViewCtx[Props],
  name : String,
  key? : String,
) -> String {
  let base = self.instance_path + "-" + name
  match key {
    Some(k) => base + "-" + k
    None => base
  }
}

///|
/// Start building an element of the given `tag` name (e.g. `"div"`, `"button"`).
pub fn[Props, Msg, R] ViewCtx::el(
  self : ViewCtx[Props],
  tag : String,
) -> ViewBuilder[Msg, R] {
  ignore(self)
  ViewBuilder::make(tag)
}

///|
/// Build a text node inside `ViewCtx`.
pub fn[Props, Msg, R] ViewCtx::text(
  self : ViewCtx[Props],
  value : String,
) -> ViewNode[Msg, R] {
  ignore(self)
  ViewNode::text(value)
}

///|
/// Build a fine-grained reactive text node backed by a `Signal` closure.
pub fn[Props, Msg, R] ViewCtx::dyn_text(
  self : ViewCtx[Props],
  compute : () -> String,
) -> ViewNode[Msg, R] {
  ignore(self)
  { raw: DynText(compute), phantom: None, }
}

///|
/// Read a reactive `Signal[T]` during rendering (tracks reads on the active graph).
pub fn[Props, T] ViewCtx::read_signal(
  self : ViewCtx[Props],
  sig : Signal[T],
) -> T {
  ignore(self)
  sig.get()
}

///|
/// Read a read-only reactive source (`ReadSignal[T]`) during rendering.
pub fn[Props, T] ViewCtx::read(
  self : ViewCtx[Props],
  source : ReadSignal[T],
) -> T {
  ignore(self)
  source.get()
}

///|
/// Observe a pure `Eq`-pruned projection of a `Signal[T]` without allocating an extra `Memo`.
pub fn[Props, T, U : Eq] ViewCtx::select(
  self : ViewCtx[Props],
  sig : Signal[T],
  project : (T) -> U,
) -> U {
  ignore(self)
  sig.select(project)
}

///|
/// Mark all child components mounted inside `body` as keep-alive (preserving offscreen state).
pub fn[Props, Msg, R] ViewCtx::keep_alive(
  self : ViewCtx[Props],
  body : (ViewCtx[Props]) -> ViewNode[Msg, R],
) -> ViewNode[Msg, R] {
  let ka_ctx : ViewCtx[Props] = {
    props_val: self.props_val,
    instance_path: self.instance_path,
    keep_alive_mode: true,
    keep_alive_scope_id: None,
    queries_map: self.queries_map,
    running_cmds: self.running_cmds,
    signal_reads: self.signal_reads,
    shared_env: self.shared_env,
    evictors: self.evictors,
    scoped_evictors: self.scoped_evictors,
  }
  body(ka_ctx)
}

///|
/// Mark child components inside `body` as keep-alive while `alive(key)` returns `true`.
/// Kept offscreen children whose `key` fails `alive(key)` are evicted and disposed on the next render.
pub fn[Props, Msg, R] ViewCtx::keep_alive_where(
  self : ViewCtx[Props],
  alive~ : (String) -> Bool,
  body : (ViewCtx[Props]) -> ViewNode[Msg, R],
) -> ViewNode[Msg, R] {
  self.evictors.push(alive)
  let ka_ctx : ViewCtx[Props] = {
    props_val: self.props_val,
    instance_path: self.instance_path,
    keep_alive_mode: true,
    keep_alive_scope_id: None,
    queries_map: self.queries_map,
    running_cmds: self.running_cmds,
    signal_reads: self.signal_reads,
    shared_env: self.shared_env,
    evictors: self.evictors,
    scoped_evictors: self.scoped_evictors,
  }
  body(ka_ctx)
}

///|
/// Mark child components inside `body` as keep-alive isolated to `scope`.
/// Eviction predicates on `scope` only apply to offscreen children mounted inside that scope.
pub fn[Props, Msg, R] ViewCtx::keep_alive_scoped(
  self : ViewCtx[Props],
  scope : KeepAliveScope,
  body : (ViewCtx[Props]) -> ViewNode[Msg, R],
) -> ViewNode[Msg, R] {
  self.scoped_evictors[scope.id] = scope.alive_fn
  let ka_ctx : ViewCtx[Props] = {
    props_val: self.props_val,
    instance_path: self.instance_path,
    keep_alive_mode: true,
    keep_alive_scope_id: Some(scope.id),
    queries_map: self.queries_map,
    running_cmds: self.running_cmds,
    signal_reads: self.signal_reads,
    shared_env: self.shared_env,
    evictors: self.evictors,
    scoped_evictors: self.scoped_evictors,
  }
  body(ka_ctx)
}

///|
/// Read a declarative component query slot's raw packed result by name (used by `QuerySlot::read`).
pub fn[Props] ViewCtx::read_query_dyn(
  self : ViewCtx[Props],
  name : String,
) -> Dyn? {
  self.queries_map.get(name)
}

///|
/// Return whether a named command (optionally scoped by `group_key`) is currently in flight.
pub fn[Props] ViewCtx::is_running_key(
  self : ViewCtx[Props],
  cmd_name : String,
  group_key? : String,
) -> Bool {
  let k = match group_key {
    Some(gk) => cmd_name + ":" + gk
    None => cmd_name
  }
  self.running_cmds.get(k).unwrap_or(false)
}
