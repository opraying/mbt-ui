/// - **Overlay**: higher-order — Fractal Elm-Architecture components (`UiComp`, `UiEmitComp`, `UpdateStep`, `EmitStep`) and the host-agnostic `RuntimeHost` / `MountedTree` engine.

///|
/// Initialization context passed to `UiComp`'s `init` callback.
pub struct InitCtx[Props, Model, Msg, R] {
  priv props_val : Props
  priv phantom_m : Model?
  priv phantom_msg : Msg?
  priv phantom_r : R?
}

///|
/// Read the initial props inside `init`.
pub fn[Props, Model, Msg, R] InitCtx::props(
  self : InitCtx[Props, Model, Msg, R],
) -> Props {
  let _ = self.phantom_m
  let _ = self.phantom_msg
  let _ = self.phantom_r
  self.props_val
}

///|
/// Produce an initial `UpdateStep` carrying `model`.
pub fn[Props, Model, Msg, R] InitCtx::set(
  self : InitCtx[Props, Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  ignore(self)
  { model: Some(model), cmds: [], phantom: None, }
}

///|
/// Update context passed to `UiComp`'s `update` callback.
pub struct UpdateCtx[Props, Model, Msg, R] {
  priv props_val : Props
  priv model_val : Model
  priv queries_map : Map[String, Dyn]
  priv phantom_msg : Msg?
  priv phantom_r : R?
}

///|
/// Read the current `Model` inside `update`.
pub fn[Props, Model, Msg, R] UpdateCtx::model(
  self : UpdateCtx[Props, Model, Msg, R],
) -> Model {
  let _ = self.phantom_msg
  let _ = self.phantom_r
  self.model_val
}

///|
/// Read the current `Props` inside `update`.
pub fn[Props, Model, Msg, R] UpdateCtx::props(
  self : UpdateCtx[Props, Model, Msg, R],
) -> Props {
  self.props_val
}

///|
/// Read a declarative `QuerySlot`'s current `AsyncResult[A, E]` inside `update`.
pub fn[Props, Model, Msg, R, A, E] UpdateCtx::query_result(
  self : UpdateCtx[Props, Model, Msg, R],
  slot : QuerySlot[Props, Model, A, E],
) -> AsyncResult[A, E] {
  match self.queries_map.get(slot.slot_name) {
    Some(d) =>
      match slot.result_slot.unpack(d) {
        Some(r) => r
        None => AsyncResult::initial()
      }
    None => AsyncResult::initial()
  }
}

///|
/// Transition to a new `Model` without issuing any Commands.
pub fn[Props, Model, Msg, R] UpdateCtx::set(
  self : UpdateCtx[Props, Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  ignore(self)
  { model: Some(model), cmds: [], phantom: None, }
}

///|
/// Keep the current `Model` unchanged and schedule one or more Commands.
pub fn[Props, Model, Msg, R] UpdateCtx::run(
  self : UpdateCtx[Props, Model, Msg, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> UpdateStep[Model, Msg, R] {
  let cmds : Array[IssuedCmd[Msg, R]] = Array(capacity=commands.length())
  for c in commands {
    cmds.push(c)
  }
  { model: Some(self.model_val), cmds, phantom: None, }
}

///|
/// Keep the current `Model` unchanged and schedule a single Command.
pub fn[Props, Model, Msg, R] UpdateCtx::run_one(
  self : UpdateCtx[Props, Model, Msg, R],
  command : IssuedCmd[Msg, R],
) -> UpdateStep[Model, Msg, R] {
  { model: Some(self.model_val), cmds: [command], phantom: None, }
}

///|
/// Immutable state transition result returned by `UiComp` `init` or `update`.
pub struct UpdateStep[Model, Msg, R] {
  priv model : Model?
  priv cmds : Array[IssuedCmd[Msg, R]]
  priv phantom : R?
}

///|
/// Replace the `Model` on an existing `UpdateStep`.
pub fn[Model, Msg, R] UpdateStep::set(
  self : UpdateStep[Model, Msg, R],
  model : Model,
) -> UpdateStep[Model, Msg, R] {
  { model: Some(model), cmds: self.cmds, phantom: self.phantom, }
}

///|
/// Attach one or more `IssuedCmd`s to run after this transition commits.
pub fn[Model, Msg, R] UpdateStep::run(
  self : UpdateStep[Model, Msg, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> UpdateStep[Model, Msg, R] {
  let cmds = self.cmds.copy()
  for c in commands {
    cmds.push(c)
  }
  { model: self.model, cmds, phantom: self.phantom, }
}

///|
/// Attach a single `IssuedCmd` to this transition step.
pub fn[Model, Msg, R] UpdateStep::run_one(
  self : UpdateStep[Model, Msg, R],
  command : IssuedCmd[Msg, R],
) -> UpdateStep[Model, Msg, R] {
  let cmds = self.cmds.copy()
  cmds.push(command)
  { model: self.model, cmds, phantom: self.phantom, }
}

///|
/// Initialization context passed to an event-emitting `UiEmitComp`.
pub struct EmitInitCtx[Props, Model, Msg, Ev, R] {
  priv props_val : Props
  priv phantom_m : Model?
  priv phantom_msg : Msg?
  priv phantom_ev : Ev?
  priv phantom_r : R?
}

///|
/// Read initial props inside `UiEmitComp`'s `init`.
pub fn[Props, Model, Msg, Ev, R] EmitInitCtx::props(
  self : EmitInitCtx[Props, Model, Msg, Ev, R],
) -> Props {
  let _ = self.phantom_m
  let _ = self.phantom_msg
  let _ = self.phantom_ev
  let _ = self.phantom_r
  self.props_val
}

///|
/// Produce an initial `EmitStep` carrying `model`.
pub fn[Props, Model, Msg, Ev, R] EmitInitCtx::set(
  self : EmitInitCtx[Props, Model, Msg, Ev, R],
  model : Model,
) -> EmitStep[Model, Msg, Ev, R] {
  ignore(self)
  { model: Some(model), cmds: [], events: [], phantom: None, }
}

///|
/// Update context passed to an event-emitting `UiEmitComp`.
pub struct EmitUpdateCtx[Props, Model, Msg, Ev, R] {
  priv props_val : Props
  priv model_val : Model
  priv queries_map : Map[String, Dyn]
  priv phantom_msg : Msg?
  priv phantom_ev : Ev?
  priv phantom_r : R?
}

///|
/// Read the current `Model` inside `UiEmitComp::update`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::model(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
) -> Model {
  let _ = self.phantom_msg
  let _ = self.phantom_ev
  let _ = self.phantom_r
  self.model_val
}

///|
/// Read the current `Props` inside `UiEmitComp::update`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::props(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
) -> Props {
  self.props_val
}

///|
/// Read a declarative `QuerySlot` inside `EmitUpdateCtx`.
pub fn[Props, Model, Msg, Ev, R, A, E] EmitUpdateCtx::query_result(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  slot : QuerySlot[Props, Model, A, E],
) -> AsyncResult[A, E] {
  match self.queries_map.get(slot.slot_name) {
    Some(d) =>
      match slot.result_slot.unpack(d) {
        Some(r) => r
        None => AsyncResult::initial()
      }
    None => AsyncResult::initial()
  }
}

///|
/// Transition to a new `Model` in `UiEmitComp`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::set(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  model : Model,
) -> EmitStep[Model, Msg, Ev, R] {
  ignore(self)
  { model: Some(model), cmds: [], events: [], phantom: None, }
}

///|
/// Keep `Model` unchanged and emit `ev` to the parent component.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::emit(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  ev : Ev,
) -> EmitStep[Model, Msg, Ev, R] {
  { model: Some(self.model_val), cmds: [], events: [ev], phantom: None, }
}

///|
/// Keep `Model` unchanged and schedule `commands`.
pub fn[Props, Model, Msg, Ev, R] EmitUpdateCtx::run(
  self : EmitUpdateCtx[Props, Model, Msg, Ev, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> EmitStep[Model, Msg, Ev, R] {
  let cmds : Array[IssuedCmd[Msg, R]] = Array(capacity=commands.length())
  for c in commands {
    cmds.push(c)
  }
  { model: Some(self.model_val), cmds, events: [], phantom: None, }
}

///|
/// Immutable state transition result returned by `UiEmitComp` `init` or `update`.
pub struct EmitStep[Model, Msg, Ev, R] {
  priv model : Model?
  priv cmds : Array[IssuedCmd[Msg, R]]
  priv events : Array[Ev]
  priv phantom : R?
}

///|
/// Update the `Model` on an `EmitStep`.
pub fn[Model, Msg, Ev, R] EmitStep::set(
  self : EmitStep[Model, Msg, Ev, R],
  model : Model,
) -> EmitStep[Model, Msg, Ev, R] {
  {
    model: Some(model),
    cmds: self.cmds,
    events: self.events,
    phantom: self.phantom,
  }
}

///|
/// Append an event `ev` to emit upward to the parent.
pub fn[Model, Msg, Ev, R] EmitStep::emit(
  self : EmitStep[Model, Msg, Ev, R],
  ev : Ev,
) -> EmitStep[Model, Msg, Ev, R] {
  let events = self.events.copy()
  events.push(ev)
  { model: self.model, cmds: self.cmds, events, phantom: self.phantom, }
}

///|
/// Append `commands` to this `EmitStep`.
pub fn[Model, Msg, Ev, R] EmitStep::run(
  self : EmitStep[Model, Msg, Ev, R],
  commands : ArrayView[IssuedCmd[Msg, R]],
) -> EmitStep[Model, Msg, Ev, R] {
  let cmds = self.cmds.copy()
  for c in commands {
    cmds.push(c)
  }
  { model: self.model, cmds, events: self.events, phantom: self.phantom, }
}

///|
/// Append a single `command` to this `EmitStep`.
pub fn[Model, Msg, Ev, R] EmitStep::run_one(
  self : EmitStep[Model, Msg, Ev, R],
  command : IssuedCmd[Msg, R],
) -> EmitStep[Model, Msg, Ev, R] {
  let cmds = self.cmds.copy()
  cmds.push(command)
  { model: self.model, cmds, events: self.events, phantom: self.phantom, }
}

///|
/// Recorded component lifecycle / message log entry for deterministic debugging and assertions.
#derive(Eq, Debug)
pub(all) struct MessageLogEntry {
  path : String
  kind : String
  detail : String
}

///|
/// A compiled pure-MoonBit UI component (`Props`, `Model`, `Msg`, `R`).
pub struct UiComp[Props, Model, Msg, R] {
  priv name : String
  priv init_fn : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R]
  priv update_fn : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[
    Model,
    Msg,
    R,
  ]
  priv view_fn : (ViewCtx[Props], Model) -> ViewNode[Msg, R]
  priv subs_fn : ((Model, Props) -> Array[SubItem[Msg, R]])?
  priv queries : Array[CompQuery[Props, Model]]
  priv shares : Array[SharedBinding[Model, Msg]]
  priv props_eq : ((Props, Props) -> Bool)?
  priv model_codec : Codec[Model]?
  priv layers : Array[LayerEntry]
  priv props_slot : SlotKey[Props]
  priv model_slot : SlotKey[Model]
  priv msg_slot : SlotKey[Msg]
  priv phantom : R?
}

///|
/// Construct a `UiComp[Props, Model, Msg, R]`.
pub fn[Props, Model, Msg, R] UiComp::make(
  name : String,
  init~ : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R],
  update~ : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[Model, Msg, R],
  view~ : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  shares? : ArrayView[SharedBinding[Model, Msg]],
  props_eq? : (Props, Props) -> Bool,
  model_codec? : Codec[Model],
) -> UiComp[Props, Model, Msg, R] {
  let qs : Array[CompQuery[Props, Model]] = []
  match queries {
    Some(list) =>
      for q in list {
        qs.push(q)
      }
    None => ()
  }
  let sh : Array[SharedBinding[Model, Msg]] = []
  match shares {
    Some(list) =>
      for s in list {
        sh.push(s)
      }
    None => ()
  }
  {
    name,
    init_fn: init,
    update_fn: update,
    view_fn: view,
    subs_fn: subscriptions,
    queries: qs,
    shares: sh,
    props_eq,
    model_codec,
    layers: [],
    props_slot: SlotKey::new(),
    model_slot: SlotKey::new(),
    msg_slot: SlotKey::new(),
    phantom: None,
  }
}

///|
/// Discharge `UiComp`'s service requirement `R` with a matching `Layer[R]`, yielding `NoEnv`.
pub fn[Props, Model, Msg, R] UiComp::provide(
  self : UiComp[Props, Model, Msg, R],
  layer : Layer[R],
) -> UiComp[Props, Model, Msg, NoEnv] {
  let merged = self.layers.copy()
  for e in layer.entries() {
    merged.push(e)
  }
  let orig_init = self.init_fn
  let orig_update = self.update_fn
  let orig_view = self.view_fn
  let orig_subs = self.subs_fn
  let _ = self.phantom
  {
    name: self.name,
    init_fn: fn(ctx) {
      let step = orig_init({
        props_val: ctx.props_val,
        phantom_m: None,
        phantom_msg: None,
        phantom_r: None,
      })
      {
        model: step.model,
        cmds: step.cmds.map(fn(c) {
          {
            payload: c.payload,
            skip_on_restore_flag: c.skip_on_restore_flag,
            phantom: None,
          }
        }),
        phantom: None,
      }
    },
    update_fn: fn(ctx, msg) {
      let step = orig_update(
        {
          props_val: ctx.props_val,
          model_val: ctx.model_val,
          queries_map: ctx.queries_map,
          phantom_msg: None,
          phantom_r: None,
        },
        msg,
      )
      {
        model: step.model,
        cmds: step.cmds.map(fn(c) {
          {
            payload: c.payload,
            skip_on_restore_flag: c.skip_on_restore_flag,
            phantom: None,
          }
        }),
        phantom: None,
      }
    },
    view_fn: fn(h, m) {
      let vn = orig_view(h, m)
      { raw: vn.raw, phantom: None, }
    },
    subs_fn: match orig_subs {
      Some(sf) =>
        Some(fn(m, p) {
          sf(m, p).map(fn(s) { { key: s.key, kind: s.kind, phantom: None, } })
        })
      None => None
    },
    queries: self.queries,
    shares: self.shares,
    props_eq: self.props_eq,
    model_codec: self.model_codec,
    layers: merged,
    props_slot: self.props_slot,
    model_slot: self.model_slot,
    msg_slot: self.msg_slot,
    phantom: None,
  }
}

///|
/// Attach a `BoundQuery` fetcher to this `UiComp` without changing its service requirement `R`.
pub fn[Props, Model, Msg, R, Args, A, E] UiComp::provide_query(
  self : UiComp[Props, Model, Msg, R],
  query : BoundQuery[Args, A, E],
) -> UiComp[Props, Model, Msg, R] {
  let merged = self.layers.copy()
  for e in query.to_layer().entries() {
    merged.push(e)
  }
  { ..self, layers: merged, }
}

///|
/// Return the component name.
pub fn[Props, Model, Msg, R] UiComp::name(
  self : UiComp[Props, Model, Msg, R],
) -> String {
  self.name
}

///|
/// Run `init` synchronously (used by `UiTesting::StoryCursor`).
pub fn[Props, Model, Msg, R] UiComp::run_init(
  self : UiComp[Props, Model, Msg, R],
  props : Props,
) -> (Model, Array[IssuedCmd[Msg, R]]) {
  let step = (self.init_fn)({
    props_val: props,
    phantom_m: None,
    phantom_msg: None,
    phantom_r: None,
  })
  match step.model {
    Some(m) => (m, step.cmds)
    None => abort("UiComp::init must call ctx.set(model)")
  }
}

///|
/// Run `update` synchronously (used by `UiTesting::StoryCursor`).
pub fn[Props, Model, Msg, R] UiComp::run_update(
  self : UiComp[Props, Model, Msg, R],
  props : Props,
  model : Model,
  msg : Msg,
  queries_map : Map[String, Dyn],
) -> (Model, Array[IssuedCmd[Msg, R]]) {
  let step = (self.update_fn)(
    {
      props_val: props,
      model_val: model,
      queries_map,
      phantom_msg: None,
      phantom_r: None,
    },
    msg,
  )
  (step.model.unwrap_or(model), step.cmds)
}

///|
/// Render `view` synchronously with `props`, `model`, and query results map.
pub fn[Props, Model, Msg, R] UiComp::run_view(
  self : UiComp[Props, Model, Msg, R],
  props : Props,
  model : Model,
  queries_map : Map[String, Dyn],
  instance_path~ : String = "root",
) -> ViewNode[Msg, R] {
  let h : ViewCtx[Props] = {
    props_val: props,
    instance_path,
    keep_alive_mode: false,
    keep_alive_scope_id: None,
    queries_map,
    running_cmds: Map([]),
    signal_reads: [],
    shared_env: Map([]),
    evictors: [],
    scoped_evictors: Map([]),
  }
  (self.view_fn)(h, model)
}

///|
fn[Props, Model, Msg, R] UiComp::run_view_internal(
  self : UiComp[Props, Model, Msg, R],
  props : Props,
  model : Model,
  queries_map : Map[String, Dyn],
  shared_env : Map[Int32, SharedProviderEntry],
  evictors : Array[(String) -> Bool],
  scoped_evictors : Map[Int32, (String) -> Bool],
  instance_path~ : String = "root",
) -> ViewNode[Msg, R] {
  let h : ViewCtx[Props] = {
    props_val: props,
    instance_path,
    keep_alive_mode: false,
    keep_alive_scope_id: None,
    queries_map,
    running_cmds: Map([]),
    signal_reads: [],
    shared_env,
    evictors,
    scoped_evictors,
  }
  (self.view_fn)(h, model)
}

///|
/// Event-emitting component (`Props`, `Model`, `Msg`, `Ev`, `R`) composed via `ViewCtx::child_on`.
pub struct UiEmitComp[Props, Model, Msg, Ev, R] {
  priv name : String
  priv init_fn : (EmitInitCtx[Props, Model, Msg, Ev, R]) -> EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ]
  priv update_fn : (EmitUpdateCtx[Props, Model, Msg, Ev, R], Msg) -> EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ]
  priv view_fn : (ViewCtx[Props], Model) -> ViewNode[Msg, R]
  priv subs_fn : ((Model, Props) -> Array[SubItem[Msg, R]])?
  priv queries : Array[CompQuery[Props, Model]]
  priv shares : Array[SharedBinding[Model, Msg]]
  priv props_eq : ((Props, Props) -> Bool)?
  priv model_codec : Codec[Model]?
  priv layers : Array[LayerEntry]
  priv props_slot : SlotKey[Props]
  priv ev_slot : SlotKey[Ev]
  priv phantom : R?
}

///|
/// Construct a `UiEmitComp[Props, Model, Msg, Ev, R]`.
pub fn[Props, Model, Msg, Ev, R] UiEmitComp::make(
  name : String,
  init~ : (EmitInitCtx[Props, Model, Msg, Ev, R]) -> EmitStep[Model, Msg, Ev, R],
  update~ : (EmitUpdateCtx[Props, Model, Msg, Ev, R], Msg) -> EmitStep[
    Model,
    Msg,
    Ev,
    R,
  ],
  view~ : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  shares? : ArrayView[SharedBinding[Model, Msg]],
  props_eq? : (Props, Props) -> Bool,
  model_codec? : Codec[Model],
) -> UiEmitComp[Props, Model, Msg, Ev, R] {
  let qs : Array[CompQuery[Props, Model]] = []
  match queries {
    Some(list) =>
      for q in list {
        qs.push(q)
      }
    None => ()
  }
  let sh : Array[SharedBinding[Model, Msg]] = []
  match shares {
    Some(list) =>
      for s in list {
        sh.push(s)
      }
    None => ()
  }
  {
    name,
    init_fn: init,
    update_fn: update,
    view_fn: view,
    subs_fn: subscriptions,
    queries: qs,
    shares: sh,
    props_eq,
    model_codec,
    layers: [],
    props_slot: SlotKey::new(),
    ev_slot: SlotKey::new(),
    phantom: None,
  }
}

///|
/// Attach a `BoundQuery` fetcher to this `UiEmitComp`.
pub fn[Props, Model, Msg, Ev, R, Args, A, E] UiEmitComp::provide_query(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
  query : BoundQuery[Args, A, E],
) -> UiEmitComp[Props, Model, Msg, Ev, R] {
  let merged = self.layers.copy()
  for e in query.to_layer().entries() {
    merged.push(e)
  }
  { ..self, layers: merged, }
}

///|
/// Discharge `UiEmitComp`'s service requirement `R` with `layer`.
pub fn[Props, Model, Msg, Ev, R] UiEmitComp::provide(
  self : UiEmitComp[Props, Model, Msg, Ev, R],
  layer : Layer[R],
) -> UiEmitComp[Props, Model, Msg, Ev, NoEnv] {
  let merged = self.layers.copy()
  for e in layer.entries() {
    merged.push(e)
  }
  let orig_init = self.init_fn
  let orig_update = self.update_fn
  let orig_view = self.view_fn
  let orig_subs = self.subs_fn
  let _ = self.phantom
  {
    name: self.name,
    init_fn: fn(ctx) {
      let step = orig_init({
        props_val: ctx.props_val,
        phantom_m: None,
        phantom_msg: None,
        phantom_ev: None,
        phantom_r: None,
      })
      {
        model: step.model,
        cmds: step.cmds.map(fn(c) {
          {
            payload: c.payload,
            skip_on_restore_flag: c.skip_on_restore_flag,
            phantom: None,
          }
        }),
        events: step.events,
        phantom: None,
      }
    },
    update_fn: fn(ctx, msg) {
      let step = orig_update(
        {
          props_val: ctx.props_val,
          model_val: ctx.model_val,
          queries_map: ctx.queries_map,
          phantom_msg: None,
          phantom_ev: None,
          phantom_r: None,
        },
        msg,
      )
      {
        model: step.model,
        cmds: step.cmds.map(fn(c) {
          {
            payload: c.payload,
            skip_on_restore_flag: c.skip_on_restore_flag,
            phantom: None,
          }
        }),
        events: step.events,
        phantom: None,
      }
    },
    view_fn: fn(h, m) {
      let vn = orig_view(h, m)
      { raw: vn.raw, phantom: None, }
    },
    subs_fn: match orig_subs {
      Some(sf) =>
        Some(fn(m, p) {
          sf(m, p).map(fn(s) { { key: s.key, kind: s.kind, phantom: None, } })
        })
      None => None
    },
    queries: self.queries,
    shares: self.shares,
    props_eq: self.props_eq,
    model_codec: self.model_codec,
    layers: merged,
    props_slot: self.props_slot,
    ev_slot: self.ev_slot,
    phantom: None,
  }
}

///|
/// Render a child `UiComp` inside the parent view (`key?` disambiguates siblings/lists).
pub fn[Props, Msg, CProps, CModel, CMsg, CR] ViewCtx::child(
  self : ViewCtx[Props],
  comp : UiComp[CProps, CModel, CMsg, CR],
  props : CProps,
  key~ : String = "",
) -> ViewNode[Msg, CR] {
  let mount_fn = fn(
    p_dyn : Dyn,
    _emit_up : (Dyn) -> Unit,
    rt : RuntimeContext,
  ) -> ChildInstance {
    mount_comp_instance(
      comp,
      p_dyn,
      None,
      rt,
      self.instance_path + "/" + comp.name + "[" + key + "]",
    )
  }
  {
    raw: Child({
      comp_name: comp.name,
      key,
      keep_alive: self.keep_alive_mode,
      keep_alive_scope: self.keep_alive_scope_id,
      props_dyn: comp.props_slot.pack(props),
      mount_fn,
      on_emit: fn(_) { None },
    }),
    phantom: None,
  }
}

///|
/// Render an event-emitting child `UiEmitComp` inside the parent view, mapping `Ev -> Msg?`.
pub fn[Props, Msg, CProps, CModel, CMsg, CEv, CR] ViewCtx::child_on(
  self : ViewCtx[Props],
  comp : UiEmitComp[CProps, CModel, CMsg, CEv, CR],
  props : CProps,
  on_emit~ : (CEv) -> Msg?,
  key~ : String = "",
) -> ViewNode[Msg, CR] {
  let ev_slot = comp.ev_slot
  let mount_fn = fn(
    p_dyn : Dyn,
    emit_up : (Dyn) -> Unit,
    rt : RuntimeContext,
  ) -> ChildInstance {
    mount_emit_instance(
      comp,
      p_dyn,
      emit_up,
      rt,
      self.instance_path + "/" + comp.name + "[" + key + "]",
    )
  }
  {
    raw: Child({
      comp_name: comp.name,
      key,
      keep_alive: self.keep_alive_mode,
      keep_alive_scope: self.keep_alive_scope_id,
      props_dyn: comp.props_slot.pack(props),
      mount_fn,
      on_emit: fn(d) {
        match ev_slot.unpack(d) {
          Some(ev) => on_emit(ev)
          None => None
        }
      },
    }),
    phantom: None,
  }
}

// ---------------------------------------------------------------------------
// Host-Agnostic Runtime Engine (shared by UiHtml SSR, UiTesting, and UiDom)
// ---------------------------------------------------------------------------

///|
/// Flattened concrete rendered node with bound event callbacks ready for SSR, `TestHost`, or `UiDom`.
pub enum RenderedNode {
  REmpty
  RText(String)
  RDynText(() -> String)
  RFragment(Array[RenderedNode])
  RElement(
    tag~ : String,
    key~ : String?,
    ref_name~ : String?,
    attrs~ : Array[(String, String)],
    dyn_attrs~ : Array[(String, () -> String)],
    props~ : Array[(String, PropValue)],
    events~ : Array[(String, PreventDefault, (DomEventPayload) -> Unit)],
    children~ : Array[RenderedNode],
  )
}

///|
/// Slow-phase timing report delivered by `RuntimeContext::set_on_slow_phase`.
#derive(Eq, Debug)
pub(all) struct PhaseTiming {
  path : String
  phase : String
  duration_ms : Int64
}

///|
/// Type-erased handle to a mounted child component instance.
pub struct ChildInstance {
  priv update_props : (Dyn) -> Unit
  priv render_fn : () -> RenderedNode
  priv park_fn : () -> Unit
  priv unpark_fn : () -> Unit
  priv dispose_fn : () -> Unit
  priv sync_queries_fn : () -> Unit
  priv sync_subs_fn : () -> Unit
  priv export_models_fn : (Map[String, Json]) -> Unit
  priv restore_models_fn : (Map[String, Json]) -> Unit
}

///|
priv struct QueryCacheEntry {
  result_dyn : Dyn
  fetched_at_ms : Int64
  mut stale : Bool
  in_flight : Bool
  mut ok_json : Json?
}

///|
/// Shared runtime context hosting the reactive `Graph`, service registry, SWR `QueryCache`,
/// pending async tasks, router URL state, `SharedSlot` providers, `Feature` handlers,
/// `QueryPersistence`, slow-phase profiler, and `MessageLog`.
pub struct RuntimeContext {
  priv graph : Graph
  priv cmd_handlers : Map[Int32, HandlerRunner]
  priv query_handlers : Map[Int32, HandlerRunner]
  priv feature_handlers : Map[Int32, FeatureMounter]
  priv mut persistence : QueryPersistenceState?
  priv stream_subs : Map[String, () -> Unit]
  priv query_cache : Map[String, QueryCacheEntry]
  priv query_query_ids : Map[String, Int32]
  priv query_reactivity_keys : Map[String, Array[String]]
  priv hydrated_queries : Map[String, Json]
  priv hydrated_models : Map[String, Json]
  priv pending_async : Array[async () -> Unit]
  priv active_switch_gen : Map[String, Int32]
  priv active_running : Map[String, Bool]
  priv router_listeners : Map[Int32, (String) -> Unit]
  priv router_blockers : Map[Int32, (BlockedAttempt) -> Unit]
  priv settled_listeners : Map[Int32, (SettledNav) -> Unit]
  priv lifecycle_listeners : Map[Int32, (MessageLogEntry) -> Unit]
  priv mut nav_index : Int32
  priv mut last_settled : SettledNav
  priv root_shared : Map[Int32, SharedProviderEntry]
  priv mut current_shared : Map[Int32, SharedProviderEntry]
  priv mut shared_rev : Int32
  priv mut query_rev : Int32
  priv mut current_url : String
  priv mut host_effect_handler : ((String, String, String) -> String)?
  priv mut on_dirty : (() -> Unit)?
  priv mut slow_phase_threshold_ms : Int64
  priv mut on_slow_phase : ((PhaseTiming) -> Unit)?
  priv log : Array[MessageLogEntry]
}

///|
/// Create a fresh `RuntimeContext`, optionally seeded with hydrated JSON state from SSR.
pub fn RuntimeContext::new(
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> RuntimeContext {
  let hydrated_queries : Map[String, Json] = Map([])
  let hydrated_models : Map[String, Json] = Map([])
  match hydrated_state {
    Some(Object(root_obj)) => {
      match root_obj.get("~query") {
        Some(Object(qobj)) =>
          for k, v in qobj {
            hydrated_queries[k] = v
          }
        _ => ()
      }
      match root_obj.get("models") {
        Some(Object(mobj)) =>
          for k, v in mobj {
            hydrated_models[k] = v
          }
        _ => ()
      }
    }
    _ => ()
  }
  {
    graph: Graph::new(),
    cmd_handlers: Map([]),
    query_handlers: Map([]),
    feature_handlers: Map([]),
    persistence: None,
    stream_subs: Map([]),
    query_cache: Map([]),
    query_query_ids: Map([]),
    query_reactivity_keys: Map([]),
    hydrated_queries,
    hydrated_models,
    pending_async: [],
    active_switch_gen: Map([]),
    active_running: Map([]),
    router_listeners: Map([]),
    router_blockers: Map([]),
    settled_listeners: Map([]),
    lifecycle_listeners: Map([]),
    nav_index: 0,
    last_settled: {
      url: initial_url,
      from: "",
      index: 0,
      quiet: false,
      scroll: true,
    },
    root_shared: Map([]),
    current_shared: Map([]),
    shared_rev: 0,
    query_rev: 0,
    current_url: initial_url,
    host_effect_handler: None,
    on_dirty: None,
    slow_phase_threshold_ms: 16L,
    on_slow_phase: None,
    log: [],
  }
}

///|
/// Register a `Layer`'s handlers into this `RuntimeContext`.
pub fn RuntimeContext::register_entries(
  self : RuntimeContext,
  entries : ArrayView[LayerEntry],
) -> Unit {
  for e in entries {
    match e {
      CmdHandler(id, runner) => self.cmd_handlers[id] = runner
      QueryHandler(id, runner) => self.query_handlers[id] = runner
      FeatureHandler(id, mounter) => self.feature_handlers[id] = mounter
      QueryPersistenceLayer(store, config) =>
        self.set_persistence(store, config)
    }
  }
}

///|
/// Attach a `QueryStore` and `QueryPersistenceConfig` to restore/save `persist: true` queries.
pub fn RuntimeContext::set_persistence(
  self : RuntimeContext,
  store : QueryStore,
  config : QueryPersistenceConfig,
) -> Unit {
  self.persistence = Some(QueryPersistenceState::load(store, config))
}

///|
/// Invalidate every cached query tagged with `reactivity_key`.
pub fn RuntimeContext::invalidate_reactivity_key(
  self : RuntimeContext,
  reactivity_key : String,
) -> Unit {
  self.invalidate_targets([ReactivityKey(reactivity_key)])
}

///|
/// Register a slow-phase profiler callback invoked when `init`, `update`, or `render`
/// meets or exceeds `threshold_ms` milliseconds.
pub fn RuntimeContext::set_on_slow_phase(
  self : RuntimeContext,
  threshold_ms~ : Int64 = 16L,
  cb : (PhaseTiming) -> Unit,
) -> Unit {
  self.slow_phase_threshold_ms = threshold_ms
  self.on_slow_phase = Some(cb)
}

///|
/// Register a listener invoked whenever a `MessageLogEntry` is recorded; returns an unsubscribe closure.
pub fn RuntimeContext::add_lifecycle_listener(
  self : RuntimeContext,
  cb : (MessageLogEntry) -> Unit,
) -> () -> Unit {
  let lid = alloc_id()
  self.lifecycle_listeners[lid] = cb
  () => self.lifecycle_listeners.remove(lid)
}

///|
fn RuntimeContext::report_phase(
  self : RuntimeContext,
  path : String,
  phase : String,
  start_ms : Int64,
) -> Unit {
  match self.on_slow_phase {
    Some(cb) => {
      let elapsed = @async.now() - start_ms
      let dur = if elapsed < 0L { 0L } else { elapsed }
      if dur >= self.slow_phase_threshold_ms {
        cb({ path, phase, duration_ms: dur, })
      }
    }
    None => ()
  }
}

///|
/// Set an imperative dirty callback invoked whenever any model or query updates.
pub fn RuntimeContext::set_on_dirty(
  self : RuntimeContext,
  cb : () -> Unit,
) -> Unit {
  self.on_dirty = Some(cb)
}

///|
/// Set a host effect callback handling DOM focus/blur/measure or browser router navigation.
pub fn RuntimeContext::set_host_effect_handler(
  self : RuntimeContext,
  cb : (String, String, String) -> String,
) -> Unit {
  self.host_effect_handler = Some(cb)
}

///|
/// Notify all subscribed router listeners that the URL changed.
pub fn RuntimeContext::notify_url(self : RuntimeContext, url : String) -> Unit {
  let prev = self.current_url
  self.current_url = url
  self.nav_index = self.nav_index + 1
  let settled : SettledNav = {
    url,
    from: prev,
    index: self.nav_index,
    quiet: false,
    scroll: true,
  }
  self.last_settled = settled
  let snap : Array[(String) -> Unit] = []
  for _, cb in self.router_listeners {
    snap.push(cb)
  }
  for cb in snap {
    cb(url)
  }
  let s_snap : Array[(SettledNav) -> Unit] = []
  for _, cb in self.settled_listeners {
    s_snap.push(cb)
  }
  for cb in s_snap {
    cb(settled)
  }
  self.mark_dirty()
}

///|
/// Return the current URL tracked by this runtime.
pub fn RuntimeContext::current_url(self : RuntimeContext) -> String {
  self.current_url
}

///|
/// Return the number of recorded `MessageLog` entries.
pub fn RuntimeContext::log_count(self : RuntimeContext) -> Int32 {
  self.log.length()
}

///|
/// Return a snapshot copy of all recorded `MessageLog` entries.
pub fn RuntimeContext::log_entries(
  self : RuntimeContext,
) -> Array[MessageLogEntry] {
  self.log.copy()
}

///|
/// Return the reactive `Graph` owned by this `RuntimeContext`.
pub fn RuntimeContext::graph(self : RuntimeContext) -> Graph {
  self.graph
}

///|
fn RuntimeContext::mark_dirty(self : RuntimeContext) -> Unit {
  match self.on_dirty {
    Some(cb) => cb()
    None => ()
  }
}

///|
fn RuntimeContext::record(
  self : RuntimeContext,
  path : String,
  kind : String,
  detail : String,
) -> Unit {
  let entry : MessageLogEntry = { path, kind, detail, }
  self.log.push(entry)
  if !self.lifecycle_listeners.is_empty() {
    let snap : Array[(MessageLogEntry) -> Unit] = []
    for _, cb in self.lifecycle_listeners {
      snap.push(cb)
    }
    for cb in snap {
      cb(entry)
    }
  }
}

///|
fn RuntimeContext::invalidate_targets(
  self : RuntimeContext,
  targets : ArrayView[QueryTarget],
) -> Unit {
  for t in targets {
    match t {
      AllEntries(qid) =>
        for cache_key, entry in self.query_cache {
          if self.query_query_ids.get(cache_key) == Some(qid) {
            entry.stale = true
            self.query_rev += 1
          }
        }
      SingleEntry(qid, args_key) => {
        let prefix = qid.to_string() + ":" + args_key
        match self.query_cache.get(prefix) {
          Some(entry) => {
            entry.stale = true
            self.query_rev += 1
          }
          None => ()
        }
      }
      ReactivityKey(rkey) =>
        for cache_key, tags in self.query_reactivity_keys {
          if tags.contains(rkey) {
            match self.query_cache.get(cache_key) {
              Some(entry) => {
                entry.stale = true
                self.query_rev += 1
              }
              None => ()
            }
          }
        }
    }
  }
}

///|
/// Drain all queued async commands and query fetches on `moonbitlang/core/async` until quiescent.
pub async fn RuntimeContext::drain_async(
  self : RuntimeContext,
  sync_all : () -> Unit,
  budget~ : Int32 = 256,
) -> Unit {
  let mut steps = 0
  while steps < budget {
    sync_all()
    if self.pending_async.is_empty() {
      break
    }
    steps += 1
    let batch = self.pending_async.copy()
    self.pending_async.clear()
    @async.with_task_group(g => {
      for task in batch {
        g.spawn_bg(() => task())
      }
    })
  }
  sync_all()
}

///|
/// Export dehydrated JSON state (`models` + `"~query"`) for SSR.
pub fn RuntimeContext::export_state_json(
  self : RuntimeContext,
  root_model_json : Json?,
) -> Json {
  let mmap : Map[String, Json] = Map([])
  match root_model_json {
    Some(mj) => mmap["root"] = mj
    None => ()
  }
  self.export_state_json_with_models(mmap)
}

///|
/// Export dehydrated JSON state (`models` keyed by instance path + `"~query"`) for SSR.
pub fn RuntimeContext::export_state_json_with_models(
  self : RuntimeContext,
  models : Map[String, Json],
) -> Json {
  let qmap : Map[String, Json] = Map([])
  for k, j in self.hydrated_queries {
    qmap[k] = j
  }
  let root : Map[String, Json] = Map([])
  root["models"] = Json::object(models)
  root["~query"] = Json::object(qmap)
  Json::object(root)
}

///|
fn[Props, Model] eval_comp_queries(
  rt : RuntimeContext,
  queries : ArrayView[CompQuery[Props, Model]],
  props : Props,
  model : Model,
  out_map : Map[String, Dyn],
) -> Unit {
  out_map.clear()
  for q in queries {
    match (q.args_fn)(props, model) {
      None => ()
      Some((args_str, args_dyn)) => {
        let cache_key = q.query_id.to_string() + ":" + args_str
        let wire_key = q.query_name + ":" + args_str
        rt.query_query_ids[cache_key] = q.query_id
        if !q.reactivity_keys.is_empty() {
          rt.query_reactivity_keys[cache_key] = q.reactivity_keys
        }
        // Check hydrated SSR cache first (zero client refetch!).
        if !rt.query_cache.contains(cache_key) {
          match rt.hydrated_queries.get(wire_key) {
            Some(hj) =>
              match q.decode_value {
                Some(dec) =>
                  match dec(hj) {
                    Some(ok_dyn) => {
                      rt.query_cache[cache_key] = {
                        result_dyn: (q.pack_success)(ok_dyn),
                        fetched_at_ms: @async.now(),
                        stale: false,
                        in_flight: false,
                        ok_json: Some(hj),
                      }
                      rt.hydrated_queries.remove(wire_key)
                    }
                    None => ()
                  }
                None => ()
              }
            None => ()
          }
        }
        // Check QueryPersistence next when not hydrated: restore persisted Success as stale!
        if !rt.query_cache.contains(cache_key) && q.persist {
          match (rt.persistence, q.decode_value) {
            (Some(ps), Some(dec)) =>
              match ps.restore_json(q.query_name, args_str) {
                Some((pj, ts)) =>
                  match dec(pj) {
                    Some(ok_dyn) =>
                      rt.query_cache[cache_key] = {
                        result_dyn: (q.pack_success)(ok_dyn),
                        fetched_at_ms: ts,
                        stale: true,
                        in_flight: false,
                        ok_json: Some(pj),
                      }
                    None => ps.drop_entry(q.query_name, args_str)
                  }
                None => ()
              }
            _ => ()
          }
        }
        let needs_fetch = match rt.query_cache.get(cache_key) {
          None => true
          Some(entry) =>
            if entry.in_flight {
              false
            } else if entry.stale {
              true
            } else if q.stale_time_ms > 0L &&
              @async.now() - entry.fetched_at_ms > q.stale_time_ms {
              true
            } else {
              false
            }
        }
        if needs_fetch {
          let prev_dyn : Dyn? = match rt.query_cache.get(cache_key) {
            Some(e) => Some(e.result_dyn)
            None => None
          }
          match rt.query_handlers.get(q.query_id) {
            Some(Sync(run_sync)) => {
              let outcome = run_sync(args_dyn)
              let now = @async.now()
              let (res_dyn, ok_json) = match outcome {
                Ok(ok_dyn) => {
                  let j : Json? = match q.encode_value {
                    Some(enc) => enc(ok_dyn)
                    None => None
                  }
                  if q.persist {
                    match (rt.persistence, j) {
                      (Some(ps), Some(val_json)) =>
                        ps.save_success(q.query_name, args_str, val_json, now)
                      _ => ()
                    }
                  }
                  ((q.pack_success)(ok_dyn), j)
                }
                Err(err_dyn) => ((q.pack_failure)(err_dyn, prev_dyn), None)
              }
              rt.query_cache[cache_key] = {
                result_dyn: res_dyn,
                fetched_at_ms: now,
                stale: false,
                in_flight: false,
                ok_json,
              }
              if ok_json is Some(j) {
                rt.hydrated_queries[wire_key] = j
              }
            }
            Some(Async(run_async)) => {
              let loading_entry : QueryCacheEntry = {
                result_dyn: (q.pack_loading)(prev_dyn),
                fetched_at_ms: 0L,
                stale: false,
                in_flight: true,
                ok_json: None,
              }
              rt.query_cache[cache_key] = loading_entry
              rt.pending_async.push(() => {
                let outcome = run_async(args_dyn)
                let now = @async.now()
                let (res_dyn, ok_json) = match outcome {
                  Ok(ok_dyn) => {
                    let j : Json? = match q.encode_value {
                      Some(enc) => enc(ok_dyn)
                      None => None
                    }
                    if q.persist {
                      match (rt.persistence, j) {
                        (Some(ps), Some(val_json)) =>
                          ps.save_success(q.query_name, args_str, val_json, now)
                        _ => ()
                      }
                    }
                    ((q.pack_success)(ok_dyn), j)
                  }
                  Err(err_dyn) => ((q.pack_failure)(err_dyn, prev_dyn), None)
                }
                rt.query_cache[cache_key] = {
                  result_dyn: res_dyn,
                  fetched_at_ms: now,
                  stale: false,
                  in_flight: false,
                  ok_json,
                }
                if ok_json is Some(j) {
                  rt.hydrated_queries[wire_key] = j
                }
                rt.query_rev += 1
                rt.mark_dirty()
              })
            }
            Some(Stream(start_stream)) => {
              match rt.stream_subs.get(cache_key) {
                Some(stop_prev) => {
                  stop_prev()
                  rt.stream_subs.remove(cache_key)
                }
                None => ()
              }
              if !rt.query_cache.contains(cache_key) {
                rt.query_cache[cache_key] = {
                  result_dyn: (q.pack_loading)(prev_dyn),
                  fetched_at_ms: 0L,
                  stale: false,
                  in_flight: true,
                  ok_json: None,
                }
              } else {
                match rt.query_cache.get(cache_key) {
                  Some(e) => e.stale = false
                  None => ()
                }
              }
              let stop = start_stream(args_dyn, fn(outcome) {
                let now = @async.now()
                let cur_prev : Dyn? = match rt.query_cache.get(cache_key) {
                  Some(e) => Some(e.result_dyn)
                  None => None
                }
                let (res_dyn, ok_json) = match outcome {
                  Ok(ok_dyn) => {
                    let j : Json? = match q.encode_value {
                      Some(enc) => enc(ok_dyn)
                      None => None
                    }
                    if q.persist {
                      match (rt.persistence, j) {
                        (Some(ps), Some(val_json)) =>
                          ps.save_success(q.query_name, args_str, val_json, now)
                        _ => ()
                      }
                    }
                    ((q.pack_success)(ok_dyn), j)
                  }
                  Err(err_dyn) => ((q.pack_failure)(err_dyn, cur_prev), None)
                }
                rt.query_cache[cache_key] = {
                  result_dyn: res_dyn,
                  fetched_at_ms: now,
                  stale: false,
                  in_flight: false,
                  ok_json,
                }
                if ok_json is Some(j) {
                  rt.hydrated_queries[wire_key] = j
                }
                rt.query_rev += 1
                rt.mark_dirty()
              })
              rt.stream_subs[cache_key] = stop
            }
            None =>
              if !rt.query_cache.contains(cache_key) {
                rt.query_cache[cache_key] = {
                  result_dyn: (q.pack_initial)(),
                  fetched_at_ms: 0L,
                  stale: false,
                  in_flight: false,
                  ok_json: None,
                }
              }
          }
        }
        match rt.query_cache.get(cache_key) {
          Some(entry) => {
            out_map[q.slot_name] = entry.result_dyn
            // Keep wire_key JSON synced for SSR export.
            if entry.ok_json is None {
              match (q.extract_ok_dyn)(entry.result_dyn) {
                Some(ok_dyn) =>
                  match q.encode_value {
                    Some(enc) => entry.ok_json = enc(ok_dyn)
                    None => ()
                  }
                None => ()
              }
            }
            match entry.ok_json {
              Some(j) => rt.hydrated_queries[wire_key] = j
              None => ()
            }
          }
          None => ()
        }
      }
    }
  }
}

///|
fn[Msg, R] run_issued_cmds(
  rt : RuntimeContext,
  path : String,
  cmds : ArrayView[IssuedCmd[Msg, R]],
  dispatch : (Msg) -> Unit,
  shared_env : Map[Int32, SharedProviderEntry],
) -> Unit {
  for cmd in cmds {
    match cmd.payload {
      InlineSync(name~, run~, ..) => {
        rt.record(path, "cmd", name)
        dispatch(run())
      }
      InlineAsync(name~, group_key~, mode~, run~) => {
        rt.record(path, "cmd", name)
        let run_key = path + ":" + group_key
        let gen = rt.active_switch_gen.get(run_key).unwrap_or(0) + 1
        rt.active_switch_gen[run_key] = gen
        rt.active_running[run_key] = true
        rt.pending_async.push(() => {
          let msg = run()
          rt.active_running[run_key] = false
          if mode != Switch || rt.active_switch_gen.get(run_key) == Some(gen) {
            dispatch(msg)
          }
        })
      }
      ServiceCall(
        service_id~,
        name~,
        group_key~,
        mode~,
        args_dyn~,
        on_success~,
        on_failure~,
        invalidates~,
        optimistic~,
      ) => {
        rt.record(path, "service", name)
        // Apply optimistic cache patches before execution, storing snapshots for rollback.
        let rollbacks : Array[(String, QueryCacheEntry?)] = []
        for p in optimistic {
          let ckey = p.query_id.to_string() + ":" + p.entry_key
          let prev = rt.query_cache.get(ckey)
          rollbacks.push((ckey, prev))
          let prev_dyn : Dyn? = match prev {
            Some(e) => Some(e.result_dyn)
            None => None
          }
          rt.query_cache[ckey] = {
            result_dyn: (p.apply_fn)(prev_dyn),
            fetched_at_ms: @async.now(),
            stale: false,
            in_flight: false,
            ok_json: None,
          }
          rt.query_rev += 1
        }
        let finish = fn(outcome : ServiceOutcome) {
          match outcome {
            Ok(ok_dyn) => {
              rt.invalidate_targets(invalidates)
              match on_success(ok_dyn) {
                Some(m) => dispatch(m)
                None => ()
              }
            }
            Err(err_dyn) => {
              for rb in rollbacks {
                match rb.1 {
                  Some(old_entry) => rt.query_cache[rb.0] = old_entry
                  None => rt.query_cache.remove(rb.0)
                }
              }
              rt.query_rev += 1
              match on_failure(err_dyn) {
                Some(m) => dispatch(m)
                None => ()
              }
            }
          }
        }
        match rt.cmd_handlers.get(service_id) {
          Some(Sync(run_sync)) => finish(run_sync(args_dyn))
          Some(Async(run_async)) => {
            let run_key = path + ":" + group_key
            let gen = rt.active_switch_gen.get(run_key).unwrap_or(0) + 1
            rt.active_switch_gen[run_key] = gen
            rt.active_running[run_key] = true
            rt.pending_async.push(() => {
              let outcome = run_async(args_dyn)
              rt.active_running[run_key] = false
              if mode != Switch ||
                rt.active_switch_gen.get(run_key) == Some(gen) {
                finish(outcome)
              }
            })
          }
          Some(Stream(_)) | None => ()
        }
      }
      HostEffect(kind~, target~, arg~, on_done~) => {
        rt.record(path, "host", kind)
        let res = match kind {
          "router_push" | "router_replace" =>
            if !rt.router_blockers.is_empty() {
              let att : BlockedAttempt = {
                kind: if kind == "router_push" {
                  "push"
                } else {
                  "replace"
                },
                url: arg,
              }
              let b_snap : Array[(BlockedAttempt) -> Unit] = []
              for _, cb in rt.router_blockers {
                b_snap.push(cb)
              }
              for cb in b_snap {
                cb(att)
              }
              "blocked"
            } else {
              let r = match rt.host_effect_handler {
                Some(h) => h(kind, target, arg)
                None => "navigated"
              }
              rt.notify_url(arg)
              r
            }
          _ =>
            match rt.host_effect_handler {
              Some(h) => h(kind, target, arg)
              None => "true"
            }
        }
        match on_done(res) {
          Some(m) => dispatch(m)
          None => ()
        }
      }
      SharedSend(slot_id~, slot_name~, msg_dyn~) => {
        rt.record(path, "shared", slot_name)
        match shared_env.get(slot_id) {
          Some(entry) => (entry.send_up)(msg_dyn)
          None => ()
        }
      }
    }
  }
}

///|
fn[Msg, R] reconcile_subs(
  rt : RuntimeContext,
  active : Map[String, () -> Unit],
  desired : ArrayView[SubItem[Msg, R]],
  dispatch : (Msg) -> Unit,
) -> Unit {
  let desired_keys : Map[String, Bool] = Map([])
  for sub in desired {
    desired_keys[sub.key] = true
    if !active.contains(sub.key) {
      match sub.kind {
        SyncSub(start) => {
          let unsub = start(dispatch)
          active[sub.key] = unsub
        }
        AsyncSub(run) => {
          let cancelled = Ref(false)
          rt.pending_async.push(() => {
            run(fn(m) { if !cancelled.val { dispatch(m) } })
          })
          active[sub.key] = () => cancelled.val = true
        }
        RouterSub(on_url) => {
          let rid = alloc_id()
          rt.router_listeners[rid] = fn(url) {
            match on_url(url) {
              Some(m) => dispatch(m)
              None => ()
            }
          }
          active[sub.key] = () => rt.router_listeners.remove(rid)
        }
        RouterBlockedSub(on_blocked) => {
          let bid = alloc_id()
          rt.router_blockers[bid] = fn(att) {
            match on_blocked(att) {
              Some(m) => dispatch(m)
              None => ()
            }
          }
          active[sub.key] = () => rt.router_blockers.remove(bid)
        }
        RouterSettledSub(on_settled) => {
          let sid = alloc_id()
          rt.settled_listeners[sid] = fn(nav) { dispatch(on_settled(nav)) }
          active[sub.key] = () => rt.settled_listeners.remove(sid)
          // Replay latest settled navigation immediately (matches upstream Router.settled).
          dispatch(on_settled(rt.last_settled))
        }
      }
    }
  }
  let to_remove : Array[String] = []
  for k, _ in active {
    if !desired_keys.contains(k) {
      to_remove.push(k)
    }
  }
  for k in to_remove {
    match active.get(k) {
      Some(stop) => stop()
      None => ()
    }
    active.remove(k)
  }
}

///|
fn[Msg] render_vnode_with_children(
  rt : RuntimeContext,
  node : VNode[Msg],
  dispatch : (Msg) -> Unit,
  children_map : Map[String, ChildInstance],
  kept_map : Map[String, (String, Int32?, ChildInstance)],
  seen_keys : Map[String, Bool],
  shared_env : Map[Int32, SharedProviderEntry],
) -> RenderedNode {
  match node {
    Empty => REmpty
    Text(s) => RText(s)
    DynText(g) => RDynText(g)
    Fragment(items) => {
      let out : Array[RenderedNode] = Array(capacity=items.length())
      for item in items {
        out.push(
          render_vnode_with_children(
            rt, item, dispatch, children_map, kept_map, seen_keys, shared_env,
          ),
        )
      }
      RFragment(out)
    }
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
      let bound_events : Array[
        (String, PreventDefault, (DomEventPayload) -> Unit),
      ] = Array(capacity=events.length())
      for ev in events {
        let handler = ev.handler
        let pd = ev.prevent_default
        bound_events.push(
          (
            ev.event,
            pd,
            fn(payload) {
              if pd == Always {
                payload.mark_default_prevented()
              }
              match handler(payload) {
                Some(m) => {
                  if pd == WhenHandled {
                    payload.mark_default_prevented()
                  }
                  dispatch(m)
                }
                None => ()
              }
            },
          ),
        )
      }
      let out_children : Array[RenderedNode] = Array(capacity=children.length())
      for c in children {
        out_children.push(
          render_vnode_with_children(
            rt, c, dispatch, children_map, kept_map, seen_keys, shared_env,
          ),
        )
      }
      RElement(
        tag~,
        key~,
        ref_name~,
        attrs~,
        dyn_attrs~,
        props~,
        events=bound_events,
        children=out_children,
      )
    }
    Child(cm) => {
      let scope_prefix = match cm.keep_alive_scope {
        Some(sid) => "scope#" + sid.to_string() + ":"
        None => ""
      }
      let ckey = scope_prefix + cm.comp_name + "[" + cm.key + "]"
      seen_keys[ckey] = true
      let prev_shared = rt.current_shared
      rt.current_shared = shared_env
      let inst = match children_map.get(ckey) {
        Some(existing) => {
          (existing.update_props)(cm.props_dyn)
          existing
        }
        None =>
          match kept_map.get(ckey) {
            Some(revived) => {
              kept_map.remove(ckey)
              (revived.2.unpark_fn)()
              (revived.2.update_props)(cm.props_dyn)
              children_map[ckey] = revived.2
              revived.2
            }
            None => {
              let on_emit = cm.on_emit
              let created = (cm.mount_fn)(
                cm.props_dyn,
                fn(ev_dyn) {
                  match on_emit(ev_dyn) {
                    Some(parent_msg) => dispatch(parent_msg)
                    None => ()
                  }
                },
                rt,
              )
              children_map[ckey] = created
              created
            }
          }
      }
      if cm.keep_alive {
        kept_map[ckey] = (cm.key, cm.keep_alive_scope, inst)
      }
      let out = (inst.render_fn)()
      rt.current_shared = prev_shared
      out
    }
  }
}

///|
fn prune_unseen_children(
  children_map : Map[String, ChildInstance],
  kept_map : Map[String, (String, Int32?, ChildInstance)],
  seen_keys : Map[String, Bool],
  evictors : ArrayView[(String) -> Bool],
  scoped_evictors : Map[Int32, (String) -> Bool],
) -> Unit {
  let dropped : Array[String] = []
  for k, _ in children_map {
    if !seen_keys.contains(k) {
      dropped.push(k)
    }
  }
  for k in dropped {
    match children_map.get(k) {
      Some(inst) =>
        if kept_map.contains(k) {
          (inst.park_fn)()
        } else {
          (inst.dispose_fn)()
        }
      None => ()
    }
    children_map.remove(k)
  }
  if !evictors.is_empty() || !scoped_evictors.is_empty() {
    let evicted : Array[String] = []
    for k, entry in kept_map {
      if !seen_keys.contains(k) {
        let mut keep = true
        match entry.1 {
          Some(sid) =>
            match scoped_evictors.get(sid) {
              Some(pred) => if !pred(entry.0) { keep = false }
              None => ()
            }
          None =>
            for pred in evictors {
              if !pred(entry.0) {
                keep = false
                break
              }
            }
        }
        if !keep {
          evicted.push(k)
        }
      }
    }
    for k in evicted {
      match kept_map.get(k) {
        Some(entry) => (entry.2.dispose_fn)()
        None => ()
      }
      kept_map.remove(k)
    }
  }
}

///|
fn[Model, Msg] init_shared_providers(
  rt : RuntimeContext,
  base_shared : Map[Int32, SharedProviderEntry],
  shares : ArrayView[SharedBinding[Model, Msg]],
  init_model : Model,
  dispatch : (Msg) -> Unit,
) -> (Map[Int32, SharedProviderEntry], Array[(Model) -> Unit]) {
  let env : Map[Int32, SharedProviderEntry] = Map([])
  for k, v in base_shared {
    env[k] = v
  }
  let syncs : Array[(Model) -> Unit] = []
  for b in shares {
    let (entry, sync_fn) = (b.init_provider)(rt, init_model, dispatch)
    env[b.slot_id] = entry
    syncs.push(sync_fn)
  }
  (env, syncs)
}

///|
fn[Props, Model, Msg, R] mount_comp_instance(
  comp : UiComp[Props, Model, Msg, R],
  props_dyn : Dyn,
  _emit_up : ((Dyn) -> Unit)?,
  rt : RuntimeContext,
  path : String,
) -> ChildInstance {
  rt.register_entries(comp.layers)
  let init_props = match comp.props_slot.unpack(props_dyn) {
    Some(p) => p
    None => abort("mount_comp_instance props type mismatch")
  }
  let props_ref : Ref[Props] = Ref(init_props)
  let queries_map : Map[String, Dyn] = Map([])
  let children_map : Map[String, ChildInstance] = Map([])
  let kept_map : Map[String, (String, Int32?, ChildInstance)] = Map([])
  let active_subs : Map[String, () -> Unit] = Map([])
  let dispatch_ref : Ref[(Msg) -> Unit] = Ref(fn(_) { () })
  let dirty : Ref[Bool] = Ref(true)
  let last_shared_rev : Ref[Int32] = Ref(-1)
  let last_query_rev : Ref[Int32] = Ref(-1)
  let cached_render : Ref[RenderedNode?] = Ref(None)
  let hydrated_m : Model? = match
    (rt.hydrated_models.get(path), comp.model_codec) {
    (Some(j), Some(codec)) => Some(codec.decode(j)) catch { _ => None }
    _ => None
  }
  let (comp_owner, (init_cmds, model_sig, my_shared, share_syncs)) = rt.graph.root(fn() {
      let (init_model, init_cmds) = match hydrated_m {
        Some(m) => (m, [])
        None => comp.run_init(init_props)
      }
      let model_sig : Signal[Model] = rt.graph.signal_with(init_model, same=(
        _,
        _,
      ) => false)
      let (my_shared, share_syncs) = init_shared_providers(
        rt,
        rt.current_shared,
        comp.shares,
        init_model,
        fn(m) { (dispatch_ref.val)(m) },
      )
      (init_cmds, model_sig, my_shared, share_syncs)
    },
  )
  let sync_queries = () => {
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    for _, child in children_map {
      (child.sync_queries_fn)()
    }
  }
  let sync_subs = () => {
    match comp.subs_fn {
      Some(sf) =>
        reconcile_subs(rt, active_subs, sf(model_sig.peek(), props_ref.val), fn(
          m,
        ) {
          (dispatch_ref.val)(m)
        })
      None => ()
    }
    for _, child in children_map {
      (child.sync_subs_fn)()
    }
  }
  dispatch_ref.val = fn(msg) {
    rt.record(path, "msg", comp.name)
    dirty.val = true
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    let (next_model, cmds) = comp.run_update(
      props_ref.val,
      model_sig.peek(),
      msg,
      queries_map,
    )
    ignore(model_sig.set(next_model))
    for sf in share_syncs {
      sf(next_model)
    }
    sync_queries()
    sync_subs()
    rt.mark_dirty()
    run_issued_cmds(rt, path, cmds, fn(m) { (dispatch_ref.val)(m) }, my_shared)
  }
  sync_queries()
  sync_subs()
  run_issued_cmds(
    rt,
    path,
    init_cmds,
    fn(m) { (dispatch_ref.val)(m) },
    my_shared,
  )
  {
    update_props: fn(next_p_dyn) {
      match comp.props_slot.unpack(next_p_dyn) {
        Some(p) => {
          let unchanged = match comp.props_eq {
            Some(eq) => eq(props_ref.val, p)
            None => false
          }
          props_ref.val = p
          if !unchanged {
            dirty.val = true
            sync_queries()
            sync_subs()
          }
        }
        None => ()
      }
    },
    render_fn: () => {
      match (comp.props_eq, cached_render.val) {
        (Some(_), Some(cached)) if !dirty.val &&
          last_shared_rev.val == rt.shared_rev &&
          last_query_rev.val == rt.query_rev => return cached
        _ => ()
      }
      let t0 = @async.now()
      sync_queries()
      let evictors : Array[(String) -> Bool] = []
      let scoped_evictors : Map[Int32, (String) -> Bool] = Map([])
      let vn = comp.run_view_internal(
        props_ref.val,
        model_sig.peek(),
        queries_map,
        my_shared,
        evictors,
        scoped_evictors,
        instance_path=path,
      )
      let seen : Map[String, Bool] = Map([])
      let rendered = render_vnode_with_children(
        rt,
        vn.raw,
        fn(m) { (dispatch_ref.val)(m) },
        children_map,
        kept_map,
        seen,
        my_shared,
      )
      prune_unseen_children(
        children_map, kept_map, seen, evictors, scoped_evictors,
      )
      dirty.val = false
      last_shared_rev.val = rt.shared_rev
      last_query_rev.val = rt.query_rev
      cached_render.val = Some(rendered)
      rt.report_phase(path, "render", t0)
      rendered
    },
    park_fn: () => {
      comp_owner.park()
      for _, c in children_map {
        (c.park_fn)()
      }
    },
    unpark_fn: () => {
      comp_owner.unpark()
      for _, c in children_map {
        (c.unpark_fn)()
      }
    },
    dispose_fn: () => {
      for _, stop in active_subs {
        stop()
      }
      active_subs.clear()
      for _, c in children_map {
        (c.dispose_fn)()
      }
      children_map.clear()
      for _, entry in kept_map {
        (entry.2.dispose_fn)()
      }
      kept_map.clear()
      comp_owner.dispose()
    },
    sync_queries_fn: sync_queries,
    sync_subs_fn: sync_subs,
    export_models_fn: fn(out_models) {
      match comp.model_codec {
        Some(codec) => out_models[path] = codec.encode(model_sig.peek())
        None => ()
      }
      for _, c in children_map {
        (c.export_models_fn)(out_models)
      }
      for _, entry in kept_map {
        (entry.2.export_models_fn)(out_models)
      }
    },
    restore_models_fn: fn(models_map) {
      match (comp.model_codec, models_map.get(path)) {
        (Some(codec), Some(j)) => {
          let decoded : Model? = Some(codec.decode(j)) catch { _ => None }
          match decoded {
            Some(m) => {
              ignore(model_sig.set(m))
              for sf in share_syncs {
                sf(m)
              }
              dirty.val = true
            }
            None => ()
          }
        }
        _ => ()
      }
      for _, c in children_map {
        (c.restore_models_fn)(models_map)
      }
      for _, entry in kept_map {
        (entry.2.restore_models_fn)(models_map)
      }
    },
  }
}

///|
fn[Props, Model, Msg, Ev, R] mount_emit_instance(
  comp : UiEmitComp[Props, Model, Msg, Ev, R],
  props_dyn : Dyn,
  emit_up : (Dyn) -> Unit,
  rt : RuntimeContext,
  path : String,
) -> ChildInstance {
  rt.register_entries(comp.layers)
  let init_props = match comp.props_slot.unpack(props_dyn) {
    Some(p) => p
    None => abort("mount_emit_instance props type mismatch")
  }
  let props_ref : Ref[Props] = Ref(init_props)
  let queries_map : Map[String, Dyn] = Map([])
  let children_map : Map[String, ChildInstance] = Map([])
  let kept_map : Map[String, (String, Int32?, ChildInstance)] = Map([])
  let active_subs : Map[String, () -> Unit] = Map([])
  let dispatch_ref : Ref[(Msg) -> Unit] = Ref(fn(_) { () })
  let dirty : Ref[Bool] = Ref(true)
  let last_shared_rev : Ref[Int32] = Ref(-1)
  let last_query_rev : Ref[Int32] = Ref(-1)
  let cached_render : Ref[RenderedNode?] = Ref(None)
  let hydrated_m : Model? = match
    (rt.hydrated_models.get(path), comp.model_codec) {
    (Some(j), Some(codec)) => Some(codec.decode(j)) catch { _ => None }
    _ => None
  }
  let (comp_owner, (init_cmds, init_events, model_sig, my_shared, share_syncs)) = rt.graph.root(fn() {
      let (init_model, init_cmds, init_events) = match hydrated_m {
        Some(m) => (m, [], [])
        None => {
          let init_step = (comp.init_fn)({
            props_val: init_props,
            phantom_m: None,
            phantom_msg: None,
            phantom_ev: None,
            phantom_r: None,
          })
          let m = match init_step.model {
            Some(m) => m
            None => abort("UiEmitComp::init must call ctx.set(model)")
          }
          (m, init_step.cmds, init_step.events)
        }
      }
      let model_sig : Signal[Model] = rt.graph.signal_with(init_model, same=(
        _,
        _,
      ) => false)
      let (my_shared, share_syncs) = init_shared_providers(
        rt,
        rt.current_shared,
        comp.shares,
        init_model,
        fn(m) { (dispatch_ref.val)(m) },
      )
      (init_cmds, init_events, model_sig, my_shared, share_syncs)
    },
  )
  let sync_queries = () => {
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    for _, child in children_map {
      (child.sync_queries_fn)()
    }
  }
  let sync_subs = () => {
    match comp.subs_fn {
      Some(sf) =>
        reconcile_subs(rt, active_subs, sf(model_sig.peek(), props_ref.val), fn(
          m,
        ) {
          (dispatch_ref.val)(m)
        })
      None => ()
    }
    for _, child in children_map {
      (child.sync_subs_fn)()
    }
  }
  dispatch_ref.val = fn(msg) {
    rt.record(path, "msg", comp.name)
    dirty.val = true
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    let step = (comp.update_fn)(
      {
        props_val: props_ref.val,
        model_val: model_sig.peek(),
        queries_map,
        phantom_msg: None,
        phantom_ev: None,
        phantom_r: None,
      },
      msg,
    )
    match step.model {
      Some(next) => {
        ignore(model_sig.set(next))
        for sf in share_syncs {
          sf(next)
        }
      }
      None => ()
    }
    sync_queries()
    sync_subs()
    for ev in step.events {
      emit_up(comp.ev_slot.pack(ev))
    }
    rt.mark_dirty()
    run_issued_cmds(
      rt,
      path,
      step.cmds,
      fn(m) { (dispatch_ref.val)(m) },
      my_shared,
    )
  }
  sync_queries()
  sync_subs()
  for ev in init_events {
    emit_up(comp.ev_slot.pack(ev))
  }
  run_issued_cmds(
    rt,
    path,
    init_cmds,
    fn(m) { (dispatch_ref.val)(m) },
    my_shared,
  )
  {
    update_props: fn(next_p_dyn) {
      match comp.props_slot.unpack(next_p_dyn) {
        Some(p) => {
          let unchanged = match comp.props_eq {
            Some(eq) => eq(props_ref.val, p)
            None => false
          }
          props_ref.val = p
          if !unchanged {
            dirty.val = true
            sync_queries()
            sync_subs()
          }
        }
        None => ()
      }
    },
    render_fn: () => {
      match (comp.props_eq, cached_render.val) {
        (Some(_), Some(cached)) if !dirty.val &&
          last_shared_rev.val == rt.shared_rev &&
          last_query_rev.val == rt.query_rev => return cached
        _ => ()
      }
      let t0 = @async.now()
      sync_queries()
      let evictors : Array[(String) -> Bool] = []
      let scoped_evictors : Map[Int32, (String) -> Bool] = Map([])
      let h : ViewCtx[Props] = {
        props_val: props_ref.val,
        instance_path: path,
        keep_alive_mode: false,
        keep_alive_scope_id: None,
        queries_map,
        running_cmds: Map([]),
        signal_reads: [],
        shared_env: my_shared,
        evictors,
        scoped_evictors,
      }
      let vn = (comp.view_fn)(h, model_sig.peek())
      let seen : Map[String, Bool] = Map([])
      let rendered = render_vnode_with_children(
        rt,
        vn.raw,
        fn(m) { (dispatch_ref.val)(m) },
        children_map,
        kept_map,
        seen,
        my_shared,
      )
      prune_unseen_children(
        children_map, kept_map, seen, evictors, scoped_evictors,
      )
      dirty.val = false
      last_shared_rev.val = rt.shared_rev
      last_query_rev.val = rt.query_rev
      cached_render.val = Some(rendered)
      rt.report_phase(path, "render", t0)
      rendered
    },
    park_fn: () => {
      comp_owner.park()
      for _, c in children_map {
        (c.park_fn)()
      }
    },
    unpark_fn: () => {
      comp_owner.unpark()
      for _, c in children_map {
        (c.unpark_fn)()
      }
    },
    dispose_fn: () => {
      for _, stop in active_subs {
        stop()
      }
      active_subs.clear()
      for _, c in children_map {
        (c.dispose_fn)()
      }
      children_map.clear()
      for _, entry in kept_map {
        (entry.2.dispose_fn)()
      }
      kept_map.clear()
      comp_owner.dispose()
    },
    sync_queries_fn: sync_queries,
    sync_subs_fn: sync_subs,
    export_models_fn: fn(out_models) {
      match comp.model_codec {
        Some(codec) => out_models[path] = codec.encode(model_sig.peek())
        None => ()
      }
      for _, c in children_map {
        (c.export_models_fn)(out_models)
      }
      for _, entry in kept_map {
        (entry.2.export_models_fn)(out_models)
      }
    },
    restore_models_fn: fn(models_map) {
      match (comp.model_codec, models_map.get(path)) {
        (Some(codec), Some(j)) => {
          let decoded : Model? = Some(codec.decode(j)) catch { _ => None }
          match decoded {
            Some(m) => {
              ignore(model_sig.set(m))
              for sf in share_syncs {
                sf(m)
              }
              dirty.val = true
            }
            None => ()
          }
        }
        _ => ()
      }
      for _, c in children_map {
        (c.restore_models_fn)(models_map)
      }
      for _, entry in kept_map {
        (entry.2.restore_models_fn)(models_map)
      }
    },
  }
}

///|
/// Mounted root component tree shared across `UiHtml` SSR, `UiTesting` `TestHost`, and `UiDom`.
pub struct MountedTree[Model, Msg] {
  priv rt : RuntimeContext
  priv get_model : () -> Model
  priv send_msg : (Msg) -> Unit
  priv set_props_dyn : (Dyn) -> Unit
  priv render_fn : () -> RenderedNode
  priv sync_all_fn : () -> Unit
  priv dispose_fn : () -> Unit
  priv export_state_fn : () -> Json
  priv restore_state_fn : (Json) -> Bool
}

///|
/// Mount a requirement-free `UiComp[Props, Model, Msg, NoEnv]` onto `rt` with initial `props`.
pub fn[Props, Model, Msg] MountedTree::mount(
  comp : UiComp[Props, Model, Msg, NoEnv],
  props : Props,
  rt : RuntimeContext,
) -> MountedTree[Model, Msg] {
  rt.register_entries(comp.layers)
  let props_ref : Ref[Props] = Ref(props)
  let queries_map : Map[String, Dyn] = Map([])
  let children_map : Map[String, ChildInstance] = Map([])
  let kept_map : Map[String, (String, Int32?, ChildInstance)] = Map([])
  let active_subs : Map[String, () -> Unit] = Map([])
  let dispatch_ref : Ref[(Msg) -> Unit] = Ref(fn(_) { () })
  let hydrated_m : Model? = match
    (rt.hydrated_models.get("root"), comp.model_codec) {
    (Some(j), Some(codec)) => Some(codec.decode(j)) catch { _ => None }
    _ => None
  }
  let init_t0 = @async.now()
  let (root_owner, (init_cmds, model_sig, my_shared, share_syncs)) = rt.graph.root(fn() {
      let (init_model, init_cmds) = match hydrated_m {
        Some(m) => (m, [])
        None => comp.run_init(props)
      }
      let model_sig : Signal[Model] = rt.graph.signal_with(init_model, same=(
        _,
        _,
      ) => false)
      let (my_shared, share_syncs) = init_shared_providers(
        rt,
        rt.root_shared,
        comp.shares,
        init_model,
        fn(m) { (dispatch_ref.val)(m) },
      )
      (init_cmds, model_sig, my_shared, share_syncs)
    },
  )
  rt.report_phase("root", "init", init_t0)
  let sync_queries = () => {
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    for _, child in children_map {
      (child.sync_queries_fn)()
    }
  }
  let sync_subs = () => {
    match comp.subs_fn {
      Some(sf) =>
        reconcile_subs(rt, active_subs, sf(model_sig.peek(), props_ref.val), fn(
          m,
        ) {
          (dispatch_ref.val)(m)
        })
      None => ()
    }
    for _, child in children_map {
      (child.sync_subs_fn)()
    }
  }
  dispatch_ref.val = fn(msg) {
    let upd_t0 = @async.now()
    eval_comp_queries(
      rt,
      comp.queries,
      props_ref.val,
      model_sig.peek(),
      queries_map,
    )
    let (next_model, cmds) = comp.run_update(
      props_ref.val,
      model_sig.peek(),
      msg,
      queries_map,
    )
    ignore(model_sig.set(next_model))
    for sf in share_syncs {
      sf(next_model)
    }
    sync_queries()
    sync_subs()
    rt.report_phase("root", "update", upd_t0)
    rt.record("root", "msg", comp.name)
    rt.mark_dirty()
    run_issued_cmds(
      rt,
      "root",
      cmds,
      fn(m) { (dispatch_ref.val)(m) },
      my_shared,
    )
  }
  sync_queries()
  sync_subs()
  run_issued_cmds(
    rt,
    "root",
    init_cmds,
    fn(m) { (dispatch_ref.val)(m) },
    my_shared,
  )
  let render_fn = () => {
    let ren_t0 = @async.now()
    sync_queries()
    let evictors : Array[(String) -> Bool] = []
    let scoped_evictors : Map[Int32, (String) -> Bool] = Map([])
    let vn = comp.run_view_internal(
      props_ref.val,
      model_sig.peek(),
      queries_map,
      my_shared,
      evictors,
      scoped_evictors,
      instance_path="root",
    )
    let seen : Map[String, Bool] = Map([])
    let rendered = render_vnode_with_children(
      rt,
      vn.raw,
      fn(m) { (dispatch_ref.val)(m) },
      children_map,
      kept_map,
      seen,
      my_shared,
    )
    prune_unseen_children(
      children_map, kept_map, seen, evictors, scoped_evictors,
    )
    rt.report_phase("root", "render", ren_t0)
    rendered
  }
  {
    rt,
    get_model: () => model_sig.peek(),
    send_msg: fn(m) { (dispatch_ref.val)(m) },
    set_props_dyn: fn(next_p_dyn) {
      match comp.props_slot.unpack(next_p_dyn) {
        Some(next_p) => {
          let unchanged = match comp.props_eq {
            Some(eq) => eq(props_ref.val, next_p)
            None => false
          }
          props_ref.val = next_p
          if !unchanged {
            sync_queries()
            sync_subs()
            rt.mark_dirty()
          }
        }
        None => ()
      }
    },
    render_fn,
    sync_all_fn: () => {
      sync_queries()
      sync_subs()
    },
    dispose_fn: () => {
      for _, stop in active_subs {
        stop()
      }
      active_subs.clear()
      for _, stop in rt.stream_subs {
        stop()
      }
      rt.stream_subs.clear()
      for _, c in children_map {
        (c.dispose_fn)()
      }
      children_map.clear()
      for _, entry in kept_map {
        (entry.2.dispose_fn)()
      }
      kept_map.clear()
      root_owner.dispose()
    },
    export_state_fn: () => {
      let all_models : Map[String, Json] = Map([])
      match comp.model_codec {
        Some(codec) => all_models["root"] = codec.encode(model_sig.peek())
        None => ()
      }
      for _, c in children_map {
        (c.export_models_fn)(all_models)
      }
      for _, entry in kept_map {
        (entry.2.export_models_fn)(all_models)
      }
      rt.export_state_json_with_models(all_models)
    },
    restore_state_fn: fn(snapshot) {
      match snapshot {
        Object(root_obj) =>
          match root_obj.get("models") {
            Some(Object(models_map)) => {
              let mut restored = false
              match (comp.model_codec, models_map.get("root")) {
                (Some(codec), Some(j)) => {
                  let decoded : Model? = Some(codec.decode(j)) catch {
                    _ => None
                  }
                  match decoded {
                    Some(m) => {
                      ignore(model_sig.set(m))
                      for sf in share_syncs {
                        sf(m)
                      }
                      restored = true
                    }
                    None => ()
                  }
                }
                _ => ()
              }
              for _, c in children_map {
                (c.restore_models_fn)(models_map)
              }
              for _, entry in kept_map {
                (entry.2.restore_models_fn)(models_map)
              }
              if restored {
                sync_queries()
                sync_subs()
                rt.mark_dirty()
              }
              restored
            }
            _ => false
          }
        _ => false
      }
    },
  }
}

///|
/// Update the root component's `Props` in place without remounting or losing model/child state.
pub fn[Props, Model, Msg] MountedTree::set_props(
  self : MountedTree[Model, Msg],
  comp : UiComp[Props, Model, Msg, NoEnv],
  props : Props,
) -> Unit {
  (self.set_props_dyn)(comp.props_slot.pack(props))
}

///|
/// Restore root and mounted child models from a JSON state snapshot produced by `export_state_json`.
/// Returns `true` when the root model was decoded and restored via its `Codec[Model]`.
pub fn[Model, Msg] MountedTree::restore_state_json(
  self : MountedTree[Model, Msg],
  snapshot : Json,
) -> Bool {
  (self.restore_state_fn)(snapshot)
}

///|
/// Read the current root `Model`.
pub fn[Model, Msg] MountedTree::model(self : MountedTree[Model, Msg]) -> Model {
  (self.get_model)()
}

///|
/// Dispatch a typed `Msg` to the root component.
pub fn[Model, Msg] MountedTree::send(
  self : MountedTree[Model, Msg],
  msg : Msg,
) -> Unit {
  (self.send_msg)(msg)
}

///|
/// Render the current `RenderedNode` tree.
pub fn[Model, Msg] MountedTree::render(
  self : MountedTree[Model, Msg],
) -> RenderedNode {
  (self.render_fn)()
}

///|
/// Drain all scheduled async commands and queries on `moonbitlang/core/async`.
pub async fn[Model, Msg] MountedTree::settle(
  self : MountedTree[Model, Msg],
  budget~ : Int32 = 256,
) -> Unit {
  self.rt.drain_async(self.sync_all_fn, budget~)
}

///|
/// Export dehydrated JSON state (`models` + `"~query"`) for SSR.
pub fn[Model, Msg] MountedTree::export_state_json(
  self : MountedTree[Model, Msg],
) -> Json {
  (self.export_state_fn)()
}

///|
/// Dispose all active subscriptions and child component trees.
pub fn[Model, Msg] MountedTree::dispose(self : MountedTree[Model, Msg]) -> Unit {
  (self.dispose_fn)()
}

///|
/// Access the underlying `RuntimeContext`.
pub fn[Model, Msg] MountedTree::runtime(
  self : MountedTree[Model, Msg],
) -> RuntimeContext {
  self.rt
}

///|
/// Host-neutral component logic without a view (`effect/ui/Component.Definition.logic` `#713`).
/// Test directly with `to_comp()` in `Story`, or attach any host view (Web `UiHtml` or Native `UiNative`) via `with_view`.
pub struct CompLogic[Props, Model, Msg, R] {
  priv name : String
  priv init : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R]
  priv update : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[
    Model,
    Msg,
    R,
  ]
  priv subscriptions : ((Model, Props) -> Array[SubItem[Msg, R]])?
  priv queries : Array[CompQuery[Props, Model]]?
  priv shares : Array[SharedBinding[Model, Msg]]?
  priv props_eq : ((Props, Props) -> Bool)?
  priv model_codec : Codec[Model]?
}

///|
/// Define host-neutral component logic (`CompLogic`) reusable across Web and Native hosts.
pub fn[Props, Model, Msg, R] CompLogic::make(
  name : String,
  init~ : (InitCtx[Props, Model, Msg, R]) -> UpdateStep[Model, Msg, R],
  update~ : (UpdateCtx[Props, Model, Msg, R], Msg) -> UpdateStep[Model, Msg, R],
  subscriptions? : (Model, Props) -> Array[SubItem[Msg, R]],
  queries? : ArrayView[CompQuery[Props, Model]],
  shares? : ArrayView[SharedBinding[Model, Msg]],
  props_eq? : (Props, Props) -> Bool,
  model_codec? : Codec[Model],
) -> CompLogic[Props, Model, Msg, R] {
  {
    name,
    init,
    update,
    subscriptions,
    queries: queries.map(fn(xs) { xs.to_owned() }),
    shares: shares.map(fn(xs) { xs.to_owned() }),
    props_eq,
    model_codec,
  }
}

///|
/// Attach a host-specific `view` function to this `CompLogic`, producing a mountable `UiComp`.
pub fn[Props, Model, Msg, R] CompLogic::with_view(
  self : CompLogic[Props, Model, Msg, R],
  view : (ViewCtx[Props], Model) -> ViewNode[Msg, R],
) -> UiComp[Props, Model, Msg, R] {
  UiComp::make(
    self.name,
    init=self.init,
    update=self.update,
    view~,
    subscriptions?=self.subscriptions,
    queries?=self.queries.map(fn(xs) { xs[:] }),
    shares?=self.shares.map(fn(xs) { xs[:] }),
    props_eq?=self.props_eq,
    model_codec?=self.model_codec,
  )
}

///|
/// Convert this `CompLogic` into a headless `UiComp` with an empty view (ideal for `Story` testing).
pub fn[Props, Model, Msg, R] CompLogic::to_comp(
  self : CompLogic[Props, Model, Msg, R],
) -> UiComp[Props, Model, Msg, R] {
  self.with_view(fn(_h, _m) { ViewNode::empty() })
}
