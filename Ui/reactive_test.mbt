///|
test "Ui::reactive_dyn, reactive_show, reactive_scoped, and owned_signal" {
  let sig = @Ui.owned_signal(1)
  let show = @Ui.owned_signal(true)
  let dyn_node : @Ui.ViewNode[Unit, @Ui.NoEnv] = @Ui.reactive_dyn(
    fn() { @Ui.ViewBuilder::make("ui:label").text_child("v=\{sig.get()}") },
    key="d",
  )
  let show_node : @Ui.ViewNode[Unit, @Ui.NoEnv] = @Ui.reactive_show(
    fn() { show.get() },
    fn() { @Ui.ViewBuilder::make("ui:label").text_child("shown") },
    key="s",
  )
  let scoped_node : @Ui.ViewNode[Unit, @Ui.NoEnv] = @Ui.reactive_scoped(
    fn() {
      let local_sig = @Ui.owned_signal(42)
      @Ui.ViewBuilder::make("ui:label").text_child("local=\{local_sig.peek()}")
    },
    key="sc",
  )
  assert_true(dyn_node.to_vnode() is Child(_))
  assert_true(show_node.to_vnode() is Child(_))
  assert_true(scoped_node.to_vnode() is Child(_))
  ignore(sig.set(2))
  assert_eq(sig.peek(), 2)
  let custom = @Ui.owned_signal_with(10, same=fn(a, b) { a / 10 == b / 10 })
  ignore(custom.set(15))
  assert_eq(custom.peek(), 10)
  ignore(custom.set(20))
  assert_eq(custom.peek(), 20)
}
