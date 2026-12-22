///|
/// A parent whose render makes the closures anew, as any view function does.
fn region_parent(
  body : (Int32, (Int32) -> Unit) -> @Ui.ViewNode[Int32, @Ui.NoEnv],
) -> @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "Parent",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, n) { ctx.set(n) },
    view=fn(_, n) {
      @Ui.ViewBuilder::make("div").children([
        @Ui.ViewBuilder::make("button")
        .attr("data-testid", "next")
        .on_click(n + 1)
        .text_child("next"),
        body(n, fn(_) { () }),
      ])
    },
  )
}

///|
async test "reactive_dyn: a parent render passes its new closure on" {
  let sig = @Ui.owned_signal("x")
  let runs = Ref(0)
  let root = @UiTesting.mount_test_root(
    region_parent(fn(n, _) {
      @Ui.reactive_dyn(key="outer", fn() {
        @Ui.reactive_dyn(key="inner", fn() {
          runs.val += 1
          @Ui.ViewBuilder::make("p")
          .attr("data-testid", "p")
          .text_child("\{n}-\{sig.get()}")
        })
      })
    }),
    (),
  )
  root.settle()
  assert_true(root.html().contains("0-x"))
  root.fire(@UiTesting.Locator::test_id("next"), "click")
  root.settle()
  assert_true(root.html().contains("1-x"))
  // It still follows its signals, once each.
  let before = runs.val
  ignore(sig.set("y"))
  root.settle()
  assert_true(root.html().contains("1-y"))
  assert_eq(runs.val, before + 1)
  root.dispose()
  ignore(sig.set("z"))
  assert_eq(runs.val, before + 1)
}

///|
async test "reactive_dyn: messages reach the parent after its render changed" {
  let root = @UiTesting.mount_test_root(
    region_parent(fn(n, _) {
      @Ui.reactive_dyn(key="r", fn() {
        @Ui.ViewBuilder::make("button")
        .attr("data-testid", "add")
        .on_click(n + 10)
        .text_child("n=\{n}")
      })
    }),
    (),
  )
  root.settle()
  for want in ["n=10", "n=20", "n=30"] {
    root.fire(@UiTesting.Locator::test_id("add"), "click")
    root.settle()
    assert_true(root.html().contains(want))
  }
  root.dispose()
}

///|
async test "reactive_scoped in a region keeps its state over parent renders" {
  let made = Ref(0)
  let root = @UiTesting.mount_test_root(
    region_parent(fn(n, _) {
      @Ui.reactive_dyn(key="r", fn() {
        @Ui.ViewBuilder::make("div").children([
          @Ui.ViewNode::text("n=\{n}"),
          @Ui.reactive_scoped(key="s", fn() {
            made.val += 1
            let s = @Ui.owned_signal(made.val)
            @Ui.reactive_dyn(key="in", fn() {
              @Ui.ViewNode::text("made=\{s.get()}")
            })
          }),
        ])
      })
    }),
    (),
  )
  root.settle()
  root.fire(@UiTesting.Locator::test_id("next"), "click")
  root.settle()
  assert_true(root.html().contains("n=1"))
  assert_true(root.html().contains("made=1"))
  root.dispose()
}
