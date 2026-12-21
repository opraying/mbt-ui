///|
test "@Ui.Bind::signal reads and writes the signal" {
  let s = @Reactive.Signal::new(1)
  let b = @Ui.Bind::signal(s)
  assert_eq(b.get(), 1)
  b.set(5)
  assert_eq(s.peek(), 5)
  assert_eq(b.peek(), 5)
  assert_eq(b.signal_id(), Some(s.id()))
}

///|
test "@Ui.Bind::of shows the snapshot and reports writes through the setter" {
  let seen : Array[Int32] = []
  let b = @Ui.Bind::of(3, fn(v) { seen.push(v) })
  b.set(4)
  assert_eq(b.get(), 3)
  assert_eq(seen, [4])
  assert_eq(b.signal_id(), None)
}

///|
test "@Ui.Bind::same compares signal identity or snapshots" {
  let s = @Reactive.Signal::new(1)
  let t = @Reactive.Signal::new(1)
  assert_true(@Ui.Bind::signal(s).same(@Ui.Bind::signal(s)))
  assert_false(@Ui.Bind::signal(s).same(@Ui.Bind::signal(t)))
  assert_true(@Ui.Bind::of(2, fn(_) { () }).same(@Ui.Bind::of(2, fn(_) { () })))
  assert_false(
    @Ui.Bind::of(2, fn(_) { () }).same(@Ui.Bind::of(3, fn(_) { () })),
  )
  assert_false(@Ui.Bind::signal(s).same(@Ui.Bind::of(1, fn(_) { () })))
}

///|
test "Bind::signal with set routes writes through the owner" {
  let s = @Reactive.Signal::new(1)
  let accept = Ref(false)
  let b = @Ui.Bind::signal(s, set=fn(v) { if accept.val { ignore(s.set(v)) } })
  b.set(2)
  assert_eq(b.peek(), 1)
  accept.val = true
  b.set(3)
  assert_eq(b.get(), 3)
}
