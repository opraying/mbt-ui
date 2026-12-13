///|
priv struct CounterCap {
  tag : Int32
}

///|
test "SubService injects isolated per-instance stream layers and disposes cleanly" {
  let _witness : CounterCap = { tag: 0, }
  assert_eq(_witness.tag, 0)
  let stream_svc : @Ui.SubService[String, Int32, @Ui.Provided[CounterCap]] = @Ui.SubService::make(
    "cap/counter_stream",
  )
  let log1 : Array[Int32] = []
  let log2 : Array[Int32] = []
  let seen_chs : Array[String] = []
  let teardowns = Ref(0)
  let comp : @Ui.UiComp[Array[Int32], Int32, Int32, @Ui.Provided[CounterCap]] = @Ui.UiComp::make(
    "StreamConsumer",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, ev) {
      ctx.props().push(ev)
      ctx.set(ev)
    },
    subscriptions=fn(_m, _p) { [stream_svc.subscribe("ch:nums", fn(n) { n })] },
    view=fn(h, n) { h.text(n.to_string()) },
  )

  let emit1 : Ref[((Int32) -> Unit)?] = { val: None, }
  let emit2 : Ref[((Int32) -> Unit)?] = { val: None, }
  let app1 = comp.provide(
    stream_svc.to_layer(fn(ch, emit) {
      seen_chs.push(ch)
      emit1.val = Some(emit)
      fn() {
        emit1.val = None
        teardowns.val += 1
      }
    }),
  )
  let app2 = comp.provide(
    stream_svc.to_layer(fn(ch, emit) {
      seen_chs.push(ch)
      emit2.val = Some(emit)
      fn() {
        emit2.val = None
        teardowns.val += 1
      }
    }),
  )

  let t1 = @Ui.MountedTree::mount(app1, log1, @Ui.RuntimeContext::new())
  let t2 = @Ui.MountedTree::mount(app2, log2, @Ui.RuntimeContext::new())
  ignore(t1.render())
  ignore(t2.render())
  assert_eq(seen_chs, ["ch:nums", "ch:nums"])
  emit1.val.unwrap()(10)
  emit1.val.unwrap()(20)
  emit2.val.unwrap()(99)
  assert_eq(log1, [10, 20])
  assert_eq(log2, [99])
  t1.dispose()
  assert_eq(teardowns.val, 1)
  assert_true(emit1.val is None)
  emit2.val.unwrap()(100)
  assert_eq(log2, [99, 100])
  t2.dispose()
  assert_eq(teardowns.val, 2)
  assert_true(emit2.val is None)
}
