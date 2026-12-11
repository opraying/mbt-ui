///|
fn dup_counter_comp() -> @Ui.UiEmitComp[Unit, Int32, String, String, @Ui.NoEnv] {
  @Ui.UiEmitComp::make(
    "DupCounter",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) { ctx.set(ctx.model() + 1).emit("clicked") },
    view=fn(h, count) {
      h
      .el("button")
      .on_click("inc")
      .text_child(h.id("c") + ":" + count.to_string())
    },
  )
}

///|
test "duplicate unkeyed child_on siblings get distinct instance_paths and independent state" {
  let counter = dup_counter_comp()
  let parent : @Ui.UiComp[Unit, Unit, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "DupParent",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(ctx.model()) },
    view=fn(h, _) {
      h
      .el("div")
      .children([
        h.child_on(counter, (), on_emit=fn(ev) { Some(ev) }),
        h.child_on(counter, (), on_emit=fn(ev) { Some(ev) }),
      ])
    },
  )
  let tree = @Ui.MountedTree::mount(parent, (), @Ui.RuntimeContext::new())
  let before = extract_text(tree.render())
  // First occurrence keeps the declared (empty) key; the duplicate receives
  // the positional `#2` suffix in its instance_path (observable via h.id()).
  assert_true(before.contains("root/DupCounter[]-c:0"))
  assert_true(before.contains("root/DupCounter[#2]-c:0"))
  // Clicking the first child increments only its own model.
  assert_true(fire_first_button(tree.render()))
  let after_first = extract_text(tree.render())
  assert_true(after_first.contains("root/DupCounter[]-c:1"))
  assert_true(after_first.contains("root/DupCounter[#2]-c:0"))
  assert_false(after_first.contains("root/DupCounter[#2]-c:1"))
  // Positional identity is stable across re-renders (no remount/reset).
  assert_eq(extract_text(tree.render()), after_first)
  tree.dispose()
}

///|
test "child_on reconciliation updates on_emit to the latest closure" {
  let counter = dup_counter_comp()
  // Model: (generation captured by the on_emit closure, received log)
  let parent : @Ui.UiComp[Unit, (Int32, Array[String]), String, @Ui.NoEnv] = @Ui.UiComp::make(
    "EmitParent",
    init=fn(ctx) { ctx.set((0, [])) },
    update=fn(ctx, msg) {
      let (gen, log) = ctx.model()
      if msg == "bump" {
        ctx.set((gen + 1, log))
      } else if msg.has_prefix("child:") {
        let next_log = log.copy()
        next_log.push(msg)
        ctx.set((gen, next_log))
      } else {
        ctx.set((gen, log))
      }
    },
    view=fn(h, st) {
      let gen = st.0
      h.child_on(counter, (), on_emit=fn(ev) {
        Some("child:g" + gen.to_string() + ":" + ev)
      })
    },
  )
  let tree = @Ui.MountedTree::mount(parent, (), @Ui.RuntimeContext::new())
  // First mount captures the generation-0 closure.
  assert_true(fire_first_button(tree.render()))
  assert_eq(tree.model().1, ["child:g0:clicked"])
  // Parent re-renders with a NEW on_emit closure (generation 1); the existing
  // child instance must receive the updated handler, not the mount-time one.
  tree.send("bump")
  let rerendered = tree.render()
  assert_true(fire_first_button(rerendered))
  assert_eq(tree.model().1, ["child:g0:clicked", "child:g1:clicked"])
  tree.dispose()
}

///|
test "ViewNode::forget_env erases the phantom requirement with output unchanged" {
  let node : @Ui.ViewNode[String, @Ui.Provided[String]] = @Ui.ViewNode::text(
    "hello",
  )
  let erased : @Ui.ViewNode[String, @Ui.NoEnv] = node.forget_env()
  assert_eq(erased.text_of(), "hello")
  assert_eq(erased.text_of(), node.text_of())
  let rich : @Ui.ViewNode[String, @Ui.Provided[String]] = @Ui.ViewNode::fragment([
      @Ui.ViewNode::text("a"),
      @Ui.ViewNode::text("b"),
    ],
  )
  assert_eq(rich.forget_env().text_of(), "ab")
}
