///|
/// A two-way value parameter (Component Authoring Spec v11 §0.3).
///
/// A stateful component takes one `value? : Bind[T]` parameter instead of
/// a controlled / uncontrolled pair:
///
/// * `Bind::signal(sig)`: the caller owns the state in a signal; the
///   component reads it (tracked) and writes changes back into it.
/// * `Bind::of(model.x, fn(v) { dispatch(SetX(v)) })`: Effect UI / TEA
///   style; the component shows the snapshot and reports a change through
///   the setter, and the caller's next render passes the new snapshot.
/// * absent: the component keeps the value in an internal signal.
///
/// Either way the component code reads with `get` and writes with `set`.
pub struct Bind[T] {
  priv sig : @Reactive.Signal[T]?
  priv snapshot : T
  priv write : (T) -> Unit
}

///|
/// Bind to a caller-owned signal: reads are tracked, writes set the signal.
/// With `set`, writes go through it instead (validate, or refuse by not
/// setting the signal; the component keeps showing the signal's value).
pub fn[T] Bind::signal(
  sig : @Reactive.Signal[T],
  set? : (T) -> Unit,
) -> Bind[T] {
  let write = match set {
    Some(f) => f
    None => fn(v) { ignore(sig.set(v)) }
  }
  { sig: Some(sig), snapshot: sig.peek(), write, }
}

///|
/// Bind to a snapshot `value` with a `set` callback (usually one that
/// dispatches a message); the caller re-renders with the new value.
pub fn[T] Bind::of(value : T, set : (T) -> Unit) -> Bind[T] {
  { sig: None, snapshot: value, write: set, }
}

///|
/// The current value. Tracked when the bind is signal-backed.
pub fn[T] Bind::get(self : Bind[T]) -> T {
  match self.sig {
    Some(s) => s.get()
    None => self.snapshot
  }
}

///|
/// The current value without tracking.
pub fn[T] Bind::peek(self : Bind[T]) -> T {
  match self.sig {
    Some(s) => s.peek()
    None => self.snapshot
  }
}

///|
/// Write a new value back to the owner (signal set, or the `of` setter).
pub fn[T] Bind::set(self : Bind[T], value : T) -> Unit {
  (self.write)(value)
}

///|
/// The id of the backing signal (`None` for `Bind::of`). Components use
/// it for props equality: two signal-backed binds are the same source only
/// when they share the signal.
pub fn[T] Bind::signal_id(self : Bind[T]) -> Int32? {
  match self.sig {
    Some(s) => Some(s.id())
    None => None
  }
}

///|
/// Props equality for binds: the same signal, or equal snapshots. The
/// setter is a callback and excluded (like event callbacks).
pub fn[T : Eq] Bind::same(self : Bind[T], other : Bind[T]) -> Bool {
  match (self.sig, other.sig) {
    (Some(a), Some(b)) => physical_equal(a, b)
    (None, None) => self.snapshot == other.snapshot
    _ => false
  }
}
