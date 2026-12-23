///|
/// Counts the views that run; `tick` is a signal only the inner region reads.
fn below_app(
  runs : Map[String, Int32],
  tick : @Reactive.Signal[Int32],
  eq~ : Bool,
) -> @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] {
  let ran = fn(name : String) { runs[name] = runs.get(name).unwrap_or(0) + 1 }
  let leaf : @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Leaf",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _) { ctx.set(ctx.model() + 1) },
    view=fn(_, n) {
      ran("leaf")
      @Ui.ViewBuilder::make("button")
      .attr("data-testid", "leaf")
      .on("click", ())
      .text_child("leaf \{n}")
    },
  )
  let other : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Other",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      ran("other")
      @Ui.ViewBuilder::make("p").text_child("other")
    },
  )
  let same : ((Unit, Unit) -> Bool)? = if eq {
    Some((_, _) => true)
  } else {
    None
  }
  let middle : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "Middle",
    props_eq?=same,
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      ran("middle")
      @Ui.ViewBuilder::make("section").children([
        @Ui.child(leaf, ()),
        @Ui.reactive_dyn(key="tick", fn() {
          ran("region")
          @Ui.ViewBuilder::make("em").text_child("tick \{tick.get()}")
        }),
      ])
    },
  )
  @Ui.UiComp::make(
    "Outer",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _) { ctx.set(ctx.model() + 1) },
    view=fn(_, n) {
      ran("outer")
      @Ui.ViewBuilder::make("div").children([
        @Ui.ViewBuilder::make("button")
        .attr("data-testid", "outer")
        .on("click", ())
        .text_child("outer \{n}"),
        @Ui.child(middle, ()),
        @Ui.child(other, ()),
      ])
    },
  )
}

///|
fn press_and_text(
  node : @Ui.RenderedNode,
  press : String,
  text : StringBuilder,
) -> Unit {
  match node {
    RText(s) => text.write_string(s + ";")
    RDynText(f) => text.write_string(f() + ";")
    RFragment(items) =>
      for item in items {
        press_and_text(item, press, text)
      }
    RElement(attrs~, events~, children~, ..) => {
      if attrs.contains(("data-testid", press)) {
        for ev in events {
          (ev.2)(@Ui.DomEventPayload::make())
        }
      }
      for child in children {
        press_and_text(child, press, text)
      }
    }
    _ => ()
  }
}

///|
fn part(node : @Ui.RenderedNode, at : Int32) -> @Ui.RenderedNode {
  match node {
    RElement(children~, ..) => children[at]
    _ => node
  }
}

///|
test "a change renders the component it is in, not the ones around it" {
  for eq in [false, true] {
    let runs : Map[String, Int32] = Map([])
    let tick = @Reactive.Graph::default_graph().signal(0)
    let rt = @Ui.RuntimeContext::new()
    let tree = @Ui.MountedTree::mount(below_app(runs, tick, eq~), (), rt)
    let marks = Ref(0)
    rt.set_on_dirty(fn() { marks.val += 1 })
    let shown = fn() {
      let node = tree.render()
      let text = StringBuilder()
      press_and_text(node, "", text)
      (node, text.to_string())
    }
    let (first, _) = shown()
    runs.clear()
    press_and_text(first, "leaf", StringBuilder())
    let (second, text) = shown()
    assert_eq(text, "outer 0;leaf 1;tick 0;other;")
    assert_eq(runs, Map([("leaf", 1)]))
    // What did not change is the same node, not one like it.
    assert_true(physical_equal(part(first, 0), part(second, 0)))
    assert_true(physical_equal(part(first, 2), part(second, 2)))
    assert_true(
      physical_equal(part(part(first, 1), 1), part(part(second, 1), 1)),
    )
    runs.clear()
    ignore(tick.set(7))
    let (third, text) = shown()
    assert_eq(text, "outer 0;leaf 1;tick 7;other;")
    assert_eq(runs, Map([("region", 1)]))
    // The outer one changes: all of it is as new as before.
    press_and_text(third, "outer", StringBuilder())
    let (fourth, text) = shown()
    assert_eq(text, "outer 1;leaf 1;tick 7;other;")
    // And what is inside still hears of changes.
    press_and_text(fourth, "leaf", StringBuilder())
    ignore(tick.set(8))
    let (_, text) = shown()
    assert_eq(text, "outer 1;leaf 2;tick 8;other;")
    assert_true(marks.val > 0)
    // Another URL may be read anywhere.
    runs.clear()
    rt.notify_url("/there")
    ignore(shown())
    assert_eq(runs.get("outer"), Some(1))
    tree.dispose()
  }
}
