/// - **Overlay**: schema — Ancestor-to-descendant reactive SharedSlot state & upward InMsg channel.

///|
priv struct SharedProviderEntry {
  sig_dyn : Dyn
  send_up : (Dyn) -> Unit
}

///|
/// Typed reactive context slot (`S` projected down from an ancestor, `InMsg` sent upward).
pub struct SharedSlot[S, InMsg] {
  priv id : Int32
  priv name : String
  priv default_val : S
  priv state_slot : SlotKey[Signal[S]]
  priv msg_slot : SlotKey[InMsg]
  priv same_fn : (S, S) -> Bool
}

///|
/// Create a `SharedSlot[S, InMsg]` with structural equality (`S : Eq`) pruning.
pub fn[S : Eq, InMsg] SharedSlot::make(
  name : String,
  default~ : S,
) -> SharedSlot[S, InMsg] {
  SharedSlot::make_with(name, default~, same=(a, b) => a == b)
}

///|
/// Create a `SharedSlot[S, InMsg]` with a custom equality predicate `same`.
pub fn[S, InMsg] SharedSlot::make_with(
  name : String,
  default~ : S,
  same~ : (S, S) -> Bool,
) -> SharedSlot[S, InMsg] {
  {
    id: alloc_id(),
    name,
    default_val: default,
    state_slot: SlotKey::new(),
    msg_slot: SlotKey::new(),
    same_fn: same,
  }
}

///|
/// Return the diagnostic name of this `SharedSlot`.
pub fn[S, InMsg] SharedSlot::name(self : SharedSlot[S, InMsg]) -> String {
  self.name
}

///|
/// Return the fallback default value used when no ancestor provides this `SharedSlot`.
pub fn[S, InMsg] SharedSlot::default_value(self : SharedSlot[S, InMsg]) -> S {
  self.default_val
}

///|
/// Type-erased ancestor provider binding attached via `shares=[slot.bind(...)]`.
pub struct SharedBinding[Model, Msg] {
  priv slot_id : Int32
  priv init_provider : (RuntimeContext, Model, (Msg) -> Unit) -> (
    SharedProviderEntry,
    (Model) -> Unit,
  )
}

///|
/// Bind this `SharedSlot` to a component's `Model` projection and optional upward `on_message` mapper.
pub fn[S, InMsg, Model, Msg] SharedSlot::bind(
  self : SharedSlot[S, InMsg],
  project~ : (Model) -> S,
  on_message? : (InMsg) -> Msg?,
) -> SharedBinding[Model, Msg] {
  let slot = self
  {
    slot_id: slot.id,
    init_provider: fn(rt, init_model, dispatch) {
      let sig = rt.graph.signal_with(project(init_model), same=slot.same_fn)
      let entry : SharedProviderEntry = {
        sig_dyn: slot.state_slot.pack(sig),
        send_up: fn(msg_box) {
          match (on_message, slot.msg_slot.unpack(msg_box)) {
            (Some(handler), Some(in_msg)) =>
              match handler(in_msg) {
                Some(parent_msg) => dispatch(parent_msg)
                None => ()
              }
            _ => ()
          }
        },
      }
      let sync_fn = fn(next_model : Model) {
        if sig.set(project(next_model)) {
          rt.shared_rev += 1
        }
      }
      (entry, sync_fn)
    },
  }
}

///|
/// Issue a command sending `msg` upward to the nearest ancestor providing `slot`.
pub fn[S, InMsg, Msg, R] send_shared(
  slot : SharedSlot[S, InMsg],
  msg : InMsg,
) -> IssuedCmd[Msg, R] {
  {
    payload: SharedSend(
      slot_id=slot.id,
      slot_name=slot.name,
      msg_dyn=slot.msg_slot.pack(msg),
    ),
    skip_on_restore_flag: false,
    phantom: None,
  }
}

///|
/// Read the current value of `slot` from the nearest ancestor provider (or `slot.default_value()`).
pub fn[Props, S, InMsg] ViewCtx::read_shared(
  self : ViewCtx[Props],
  slot : SharedSlot[S, InMsg],
) -> S {
  match self.shared_env.get(slot.id) {
    Some(entry) =>
      match slot.state_slot.unpack(entry.sig_dyn) {
        Some(sig) => sig.get()
        None => slot.default_val
      }
    None => slot.default_val
  }
}

///|
/// Observe an `Eq`-pruned projection of `slot` from the nearest ancestor provider.
pub fn[Props, S, InMsg, U : Eq] ViewCtx::read_shared_select(
  self : ViewCtx[Props],
  slot : SharedSlot[S, InMsg],
  project : (S) -> U,
) -> U {
  match self.shared_env.get(slot.id) {
    Some(entry) =>
      match slot.state_slot.unpack(entry.sig_dyn) {
        Some(sig) => sig.select(project)
        None => project(slot.default_val)
      }
    None => project(slot.default_val)
  }
}

///|
/// Seed a root-level `SharedSlot` directly into `RuntimeContext` (used by `UiTesting` isolated scenes).
/// Returns the live `Signal[S]` whose writes update descendants and mark the tree dirty.
pub fn[S, InMsg] RuntimeContext::provide_shared(
  self : RuntimeContext,
  slot : SharedSlot[S, InMsg],
  initial : S,
  on_message? : (InMsg) -> Unit,
) -> Signal[S] {
  let sig = self.graph.signal_with(initial, same=slot.same_fn)
  ignore(
    sig.subscribe(fn(_) {
      self.shared_rev += 1
      self.mark_dirty()
    }),
  )
  let entry : SharedProviderEntry = {
    sig_dyn: slot.state_slot.pack(sig),
    send_up: fn(msg_box) {
      match (on_message, slot.msg_slot.unpack(msg_box)) {
        (Some(handler), Some(in_msg)) => handler(in_msg)
        _ => ()
      }
    },
  }
  self.root_shared[slot.id] = entry
  self.current_shared[slot.id] = entry
  self.shared_rev += 1
  sig
}
