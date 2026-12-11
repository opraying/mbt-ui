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

///|
test "bound child emissions during mounting are deferred until all bound children mount" {
  let inits = Ref(0)
  let emitter : @Ui.UiEmitComp[String, Int32, String, String, @Ui.NoEnv] = @Ui.UiEmitComp::make(
    "DeferredEmitter",
    init=fn(ctx) {
      inits.val += 1
      ctx.set(0).emit("init:" + ctx.props())
    },
    update=fn(ctx, _msg) { ctx.set(ctx.model() + 1) },
    view=fn(h, m) {
      h
      .el("button")
      .on_click("click")
      .text_child(h.props() + "=" + m.to_string())
    },
  )
  // Model: (bound keys, received log) — keys must stay separate from the
  // log, or every dispatched init message would look like a new bound key.
  let many_slot : @Ui.BoundChildManySlot[
    Unit,
    (Array[String], Array[String]),
    String,
    @Ui.NoEnv,
  ] = emitter.bind_child_many(
    "deferred-panes",
    keys=fn(st, _p) { st.0 },
    props=fn(_st, _p, k) { k },
    on_emit=fn(ev, key) { Some(key + "->" + ev) },
  )
  let host : @Ui.UiComp[Unit, (Array[String], Array[String]), String, @Ui.NoEnv] = @Ui.UiComp::make(
    "DeferredHost",
    init=fn(ctx) { ctx.set((["a", "b"], [])) },
    update=fn(ctx, msg) {
      let (keys, log0) = ctx.model()
      let log = log0.copy()
      // Record how many bound children had mounted when this message was
      // dispatched: deferred init emissions flush only after the whole
      // `sync_bound_children` pass, so both must already be mounted (@2).
      log.push(msg + "@" + inits.val.to_string())
      ctx.set((keys, log))
    },
    children=[many_slot.decl()],
    view=fn(h, st) { many_slot.place(h, st.0[0]) },
  )
  let tree = @Ui.MountedTree::mount(host, (), @Ui.RuntimeContext::new())
  assert_eq(inits.val, 2)
  assert_eq(tree.model().1, ["a->init:a@2", "b->init:b@2"])
  assert_eq(extract_text(tree.render()), "a=0")
  tree.dispose()
}

///|
test "feature_on reconciliation updates on_emit through to_emit_layer re-bridging" {
  let picker_feat : @Ui.Feature[Unit, String] = @Ui.Feature::make(
    "RefreshPicker",
  )
  let picker_impl = dup_counter_comp()
  // Model: (generation captured by the on_emit closure, received log)
  let parent : @Ui.UiComp[Unit, (Int32, Array[String]), String, @Ui.NoEnv] = @Ui.UiComp::make(
    "FeatureEmitParent",
    init=fn(ctx) { ctx.set((0, [])) },
    update=fn(ctx, msg) {
      let (gen, log) = ctx.model()
      if msg == "bump" {
        ctx.set((gen + 1, log))
      } else {
        let next_log = log.copy()
        next_log.push(msg)
        ctx.set((gen, next_log))
      }
    },
    view=fn(h, st) {
      let gen = st.0
      h.feature_on(picker_feat, (), on_emit=fn(ev) {
        Some("child:g" + gen.to_string() + ":" + ev)
      })
    },
  )
  let provided = parent.provide(picker_feat.to_emit_layer(picker_impl))
  let tree = @Ui.MountedTree::mount(provided, (), @Ui.RuntimeContext::new())
  assert_true(fire_first_button(tree.render()))
  assert_eq(tree.model().1, ["child:g0:clicked"])
  // Parent re-renders with a NEW on_emit closure (generation 1); the feature
  // instance must be re-bridged onto it, not keep the mount-time handler.
  tree.send("bump")
  let rerendered = tree.render()
  assert_true(fire_first_button(rerendered))
  assert_eq(tree.model().1, ["child:g0:clicked", "child:g1:clicked"])
  tree.dispose()
}

///|
test "forget_env subtree still resolves ancestor feature capability under the same ancestors" {
  let erase_feat : @Ui.Feature[String, String] = @Ui.Feature::make(
    "ErasePicker",
  )
  let erase_impl : @Ui.UiEmitComp[String, Int32, String, String, @Ui.NoEnv] = @Ui.UiEmitComp::make(
    "EraseImpl",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) { ctx.emit("picked:" + ctx.props()) },
    view=fn(h, _m) {
      h.el("button").on_click("pick").text_child("pick-" + h.props())
    },
  )
  let parent : @Ui.UiComp[Unit, Array[String], String, @Ui.NoEnv] = @Ui.UiComp::make(
    "EraseParent",
    init=fn(ctx) { ctx.set([]) },
    update=fn(ctx, msg) {
      let log = ctx.model().copy()
      log.push(msg)
      ctx.set(log)
    },
    view=fn(h, _) {
      // Erase the feature requirement, then place the subtree back under
      // the same ancestors (same parent mount / RuntimeContext layer) that
      // provide the feature implementation.
      let feat_node : @Ui.ViewNode[String, @Ui.Provided[String]] = h.feature_on(
        erase_feat,
        "hello",
        on_emit=fn(ev) { Some(ev) },
        fallback=() => h.text("NO_FEAT"),
      )
      let erased : @Ui.ViewNode[String, @Ui.NoEnv] = feat_node.forget_env()
      erased.relax()
    },
  )
  let provided = parent.provide(erase_feat.to_emit_layer(erase_impl))
  let tree = @Ui.MountedTree::mount(provided, (), @Ui.RuntimeContext::new())
  let rendered = tree.render()
  // Real capability resolution: the feature handler from the ancestor layer
  // mounts the impl (button), rather than rendering the fallback.
  let rendered_text = extract_text(rendered)
  assert_true(rendered_text.contains("pick-hello"))
  assert_false(rendered_text.contains("NO_FEAT"))
  assert_true(fire_first_button(rendered))
  assert_eq(tree.model(), ["picked:hello"])
  tree.dispose()
}
