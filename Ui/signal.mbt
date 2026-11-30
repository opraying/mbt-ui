/// - **Overlay**: raii-async — Zero-FFI universal existential witness (`SlotKey`/`Dyn`) and push-pull reactive `Graph` (`Signal`, `Memo`, `Effect`, `Owner`, `batch`, `select`).

///|
let next_slot_key_id : Ref[Int32] = Ref(1)

///|
/// Allocate a fresh monotonic unique integer id for keys, commands, queries, or instances.
pub fn alloc_id() -> Int32 {
  let id = next_slot_key_id.val
  next_slot_key_id.val = id + 1
  id
}

///|
/// Zero-FFI type-safe existential witness key (`native + js`).
/// Packs and unpacks values of type `T` through a private typed cell in O(1) without `%identity`.
pub struct SlotKey[T] {
  priv id : Int32
  priv cell : Ref[T?]
}

///|
/// Type-erased value produced by `SlotKey::pack`, recoverable only by the originating `SlotKey[T]`.
pub struct Dyn {
  priv key_id : Int32
  priv write : () -> Unit
}

///|
/// Create a unique `SlotKey[T]` witness.
pub fn[T] SlotKey::new() -> SlotKey[T] {
  { id: alloc_id(), cell: Ref(None), }
}

///|
/// Return the unique numeric identifier of this `SlotKey`.
pub fn[T] SlotKey::id(self : SlotKey[T]) -> Int32 {
  self.id
}

///|
/// Pack a typed `value` into a `Dyn` container keyed by `self`.
pub fn[T] SlotKey::pack(self : SlotKey[T], value : T) -> Dyn {
  let cell = self.cell
  { key_id: self.id, write: () => cell.val = Some(value), }
}

///|
/// Unpack `box` back into `T` if and only if it was packed by `self`.
pub fn[T] SlotKey::unpack(self : SlotKey[T], box : Dyn) -> T? {
  if box.key_id != self.id {
    return None
  }
  self.cell.val = None
  (box.write)()
  let out = self.cell.val
  self.cell.val = None
  out
}

///|
/// Owner scope identifier in a reactive `Graph`.
#derive(Eq, Debug)
pub struct Owner(Int32)

///|
priv struct ObserverEntry {
  id : Int32
  owner : Int32
  mut disposed : Bool
  mut dirty : Bool
  mut pred : (() -> Bool)?
  run : () -> Unit
}

///|
/// Deterministic push-pull reactive dependency graph (`Signal`, `Memo`, `Effect`, `Owner`, `batch`).
pub struct Graph {
  priv mut next_node : Int32
  priv mut current_owner : Int32
  priv mut current_observer : ObserverEntry?
  priv mut batch_depth : Int32
  priv pending : Array[ObserverEntry]
  priv owner_cleanups : Map[Int32, Array[() -> Unit]]
  priv owner_children : Map[Int32, Array[Int32]]
  priv signal_subs : Map[Int32, Array[ObserverEntry]]
}

///|
let default_graph_cell : Ref[Graph?] = Ref(None)

///|
/// Create a fresh isolated reactive `Graph`.
pub fn Graph::new() -> Graph {
  {
    next_node: 1,
    current_owner: 0,
    current_observer: None,
    batch_depth: 0,
    pending: [],
    owner_cleanups: Map([]),
    owner_children: Map([]),
    signal_subs: Map([]),
  }
}

///|
/// Return the process-default reactive `Graph` (used by standalone `Signal::new`).
pub fn Graph::default_graph() -> Graph {
  match default_graph_cell.val {
    Some(g) => g
    None => {
      let g = Graph::new()
      default_graph_cell.val = Some(g)
      g
    }
  }
}

///|
fn Graph::alloc_node(self : Graph) -> Int32 {
  let id = self.next_node
  self.next_node += 1
  id
}

///|
/// Create a child `Owner` scope under the current owner and execute `body` inside it.
pub fn[T] Graph::with_owner(self : Graph, body : (Owner) -> T) -> T {
  let parent = self.current_owner
  let oid = self.alloc_node()
  match self.owner_children.get(parent) {
    Some(children) => children.push(oid)
    None => self.owner_children[parent] = [oid]
  }
  self.owner_cleanups[oid] = []
  self.current_owner = oid
  let out = body(Owner(oid))
  self.current_owner = parent
  out
}

///|
/// Register a cleanup callback attached to the current `Owner`.
pub fn Graph::on_cleanup(self : Graph, cleanup : () -> Unit) -> Unit {
  let oid = self.current_owner
  match self.owner_cleanups.get(oid) {
    Some(list) => list.push(cleanup)
    None => self.owner_cleanups[oid] = [cleanup]
  }
}

///|
/// Dispose an `Owner` scope and all nested child owners, running registered cleanups LIFO.
pub fn Graph::dispose_owner(self : Graph, owner : Owner) -> Unit {
  let Owner(oid) = owner
  match self.owner_children.get(oid) {
    Some(children) => {
      for child in children {
        self.dispose_owner(Owner(child))
      }
      self.owner_children.remove(oid)
    }
    None => ()
  }
  match self.owner_cleanups.get(oid) {
    Some(cleanups) => {
      let mut i = cleanups.length() - 1
      while i >= 0 {
        cleanups[i]()
        i -= 1
      }
      self.owner_cleanups.remove(oid)
    }
    None => ()
  }
}

///|
/// Run `body` without tracking signal reads in the enclosing observer.
pub fn[T] Graph::untrack(self : Graph, body : () -> T) -> T {
  let prev = self.current_observer
  self.current_observer = None
  let out = body()
  self.current_observer = prev
  out
}

///|
/// Group multiple signal writes into a single glitch-free flush.
pub fn[T] Graph::batch(self : Graph, body : () -> T) -> T {
  self.batch_depth += 1
  let out = body()
  self.batch_depth -= 1
  if self.batch_depth == 0 {
    self.flush()
  }
  out
}

///|
fn Graph::track(self : Graph, sig_id : Int32, pred : (() -> Bool)?) -> Unit {
  match self.current_observer {
    None => ()
    Some(obs) => {
      if obs.disposed {
        return
      }
      let subs = match self.signal_subs.get(sig_id) {
        Some(list) => list
        None => {
          let list : Array[ObserverEntry] = []
          self.signal_subs[sig_id] = list
          list
        }
      }
      for existing in subs {
        if existing.id == obs.id {
          if pred is None {
            existing.pred = None
          }
          return
        }
      }
      subs.push({
        id: obs.id,
        owner: obs.owner,
        disposed: obs.disposed,
        dirty: false,
        pred,
        run: obs.run,
      })
    }
  }
}

///|
fn Graph::notify(self : Graph, sig_id : Int32) -> Unit {
  match self.signal_subs.get(sig_id) {
    None => ()
    Some(subs) => {
      let alive : Array[ObserverEntry] = []
      for sub in subs {
        if !sub.disposed {
          let changed = match sub.pred {
            Some(p) => self.untrack(p)
            None => true
          }
          if changed && !sub.dirty {
            sub.dirty = true
            self.pending.push(sub)
          }
          alive.push(sub)
        }
      }
      self.signal_subs[sig_id] = alive
    }
  }
  if self.batch_depth == 0 {
    self.flush()
  }
}

///|
fn Graph::flush(self : Graph) -> Unit {
  let mut guard_steps = 0
  while !self.pending.is_empty() && guard_steps < 10000 {
    guard_steps += 1
    let queue = self.pending.copy()
    self.pending.clear()
    for obs in queue {
      if !obs.disposed && obs.dirty {
        obs.dirty = false
        (obs.run)()
      }
    }
  }
}

///|
/// A reactive state cell (the pure-MoonBit counterpart to Effect `Atom`).
pub struct Signal[T] {
  priv graph : Graph
  priv id : Int32
  priv mut value : T
  priv same : (T, T) -> Bool
  priv listeners : Array[(Int32, (T) -> Unit)]
}

///|
/// Create a standalone reactive `Signal[T]` on the default graph using `Eq` comparison.
pub fn[T : Eq] Signal::new(value : T) -> Signal[T] {
  Graph::default_graph().signal(value)
}

///|
/// Create a `Signal[T]` on `self` using `Eq` comparison.
pub fn[T : Eq] Graph::signal(self : Graph, value : T) -> Signal[T] {
  self.signal_with(value, same=(a, b) => a == b)
}

///|
/// Create a `Signal[T]` on `self` with a custom equality predicate `same`.
pub fn[T] Graph::signal_with(
  self : Graph,
  value : T,
  same~ : (T, T) -> Bool,
) -> Signal[T] {
  { graph: self, id: self.alloc_node(), value, same, listeners: [], }
}

///|
/// Read the signal value and register a dependency if inside a `Memo` or `Effect`.
pub fn[T] Signal::get(self : Signal[T]) -> T {
  self.graph.track(self.id, None)
  self.value
}

///|
/// Read the signal value without registering a reactive dependency.
pub fn[T] Signal::peek(self : Signal[T]) -> T {
  self.value
}

///|
/// Observe a pure projection `project(value)` without allocating an intermediate `Memo`.
/// Subsequent writes leaving the projected `U` equal do not wake the observer.
pub fn[T, U : Eq] Signal::select(self : Signal[T], project : (T) -> U) -> U {
  self.select_with(project, same=(a, b) => a == b)
}

///|
/// Observe a pure projection `project(value)` using a custom equality predicate `same`.
pub fn[T, U] Signal::select_with(
  self : Signal[T],
  project : (T) -> U,
  same~ : (U, U) -> Bool,
) -> U {
  let projected = self.graph.untrack(() => project(self.value))
  self.graph.track(
    self.id,
    Some(() => !same(self.graph.untrack(() => project(self.value)), projected)),
  )
  projected
}

///|
/// Write `next` to the signal; notifies observers and subscribers when it differs.
pub fn[T] Signal::set(self : Signal[T], next : T) -> Bool {
  if (self.same)(self.value, next) {
    return false
  }
  self.value = next
  let snapshot = self.listeners.copy()
  for entry in snapshot {
    (entry.1)(next)
  }
  self.graph.notify(self.id)
  true
}

///|
/// Update the signal in place with `f(current)`.
pub fn[T] Signal::update(self : Signal[T], f : (T) -> T) -> Bool {
  self.set(f(self.value))
}

///|
/// Subscribe an imperative listener to signal changes; returns a cancel closure.
pub fn[T] Signal::subscribe(
  self : Signal[T],
  on_change : (T) -> Unit,
) -> () -> Unit {
  let sid = alloc_id()
  self.listeners.push((sid, on_change))
  () => {
    let kept : Array[(Int32, (T) -> Unit)] = []
    for entry in self.listeners {
      if entry.0 != sid {
        kept.push(entry)
      }
    }
    self.listeners.clear()
    for entry in kept {
      self.listeners.push(entry)
    }
  }
}

///|
/// A cached derived reactive computation.
pub struct Memo[T] {
  priv signal : Signal[T]
}

///|
/// Create a derived `Memo[T]` owned by the current `Owner`.
pub fn[T : Eq] Graph::memo(self : Graph, compute : () -> T) -> Memo[T] {
  self.memo_with(compute, same=(a, b) => a == b)
}

///|
/// Create a derived `Memo[T]` with custom equality `same`.
pub fn[T] Graph::memo_with(
  self : Graph,
  compute : () -> T,
  same~ : (T, T) -> Bool,
) -> Memo[T] {
  let initial = self.untrack(compute)
  let sig = self.signal_with(initial, same~)
  let _ = self.effect(() => {
    let next = compute()
    ignore(sig.set(next))
  })
  { signal: sig, }
}

///|
/// Read the memoized value, tracking dependencies in the active observer.
pub fn[T] Memo::get(self : Memo[T]) -> T {
  self.signal.get()
}

///|
/// Read the memoized value without tracking dependencies.
pub fn[T] Memo::peek(self : Memo[T]) -> T {
  self.signal.peek()
}

///|
/// Handle to a running reactive `Effect` that can be disposed manually or via its `Owner`.
pub struct ReactiveEffect {
  priv dispose_fn : () -> Unit
}

///|
/// Dispose this reactive effect immediately.
pub fn ReactiveEffect::dispose(self : ReactiveEffect) -> Unit {
  (self.dispose_fn)()
}

///|
/// Register a reactive effect that runs immediately and re-runs whenever tracked signals change.
pub fn Graph::effect(self : Graph, body : () -> Unit) -> ReactiveEffect {
  let obs_id = self.alloc_node()
  let oid = self.current_owner
  let disposed = Ref(false)
  let entry_ref : Ref[ObserverEntry?] = Ref(None)
  let run_fn = () => {
    if disposed.val {
      return
    }
    let prev = self.current_observer
    self.current_observer = entry_ref.val
    body()
    self.current_observer = prev
  }
  let entry : ObserverEntry = {
    id: obs_id,
    owner: oid,
    disposed: false,
    dirty: false,
    pred: None,
    run: run_fn,
  }
  entry_ref.val = Some(entry)
  let dispose_fn = () => {
    if !disposed.val {
      disposed.val = true
      entry.disposed = true
      for _, subs in self.signal_subs {
        for s in subs {
          if s.id == obs_id {
            s.disposed = true
          }
        }
      }
    }
  }
  self.on_cleanup(dispose_fn)
  run_fn()
  { dispose_fn, }
}
