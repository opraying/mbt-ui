/// Whitebox coverage for bound-child `on_emit` refresh in
/// `sync_bound_children`: the public `bind_child` fixes `on_emit` at
/// slot-creation time, so minting a fresh `on_emit` closure per parent
/// re-render (which is what reconciliation must push into the live bound
/// instance) requires constructing a `CompChild` decl in-package.

///|
fn wb_bound_counter() -> UiEmitComp[Unit, Int32, String, String, NoEnv] {
  UiEmitComp::make(
    "WbBoundCounter",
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
fn wb_fire_first_button(node : RenderedNode) -> Bool {
  match node {
    RElement(tag="button", events~, ..) => {
      for ev in events {
        if ev.0 == "click" {
          (ev.2)(DomEventPayload::make())
          return true
        }
      }
      false
    }
    RElement(children~, ..) => {
      for c in children {
        if wb_fire_first_button(c) {
          return true
        }
      }
      false
    }
    RFragment(xs) => {
      for c in xs {
        if wb_fire_first_button(c) {
          return true
        }
      }
      false
    }
    _ => false
  }
}

///|
test "bound child (bind_child/BoundPlace) reconciliation updates on_emit to the latest closure" {
  let counter = wb_bound_counter()
  let base_slot : BoundChildSlot[Unit, (Int32, Array[String]), String, NoEnv] = counter.bind_child(
    "wb-bound-counter",
    props=fn(_st, _p) { () },
    on_emit=fn(ev) { Some(ev) },
  )
  let base_decl = base_slot.decl()
  // Wrap the real `bind_child` decl so `eval` mints a new `on_emit`
  // capturing the parent model's generation on every sync.
  let wrapped_decl : CompChild[Unit, (Int32, Array[String]), String, NoEnv] = {
    name: base_decl.name,
    eval: fn(model, props) {
      let gen = model.0
      (base_decl.eval)(model, props).map(fn(spec) {
        {
          slot_name: spec.slot_name,
          item_key: spec.item_key,
          instance_key: spec.instance_key,
          props_dyn: spec.props_dyn,
          mount_fn: spec.mount_fn,
          on_emit: fn(d) {
            match (spec.on_emit)(d) {
              Some(m) => Some("child:g" + gen.to_string() + ":" + m)
              None => None
            }
          },
        }
      })
    },
    phantom: None,
  }
  // Model: (generation captured by the on_emit closure, received log)
  let parent : UiComp[Unit, (Int32, Array[String]), String, NoEnv] = UiComp::make(
    "WbBoundEmitParent",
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
    children=[wrapped_decl],
    view=fn(h, _) { base_slot.place(h) },
  )
  let tree = MountedTree::mount(parent, (), RuntimeContext::new())
  assert_true(wb_fire_first_button(tree.render()))
  assert_eq(tree.model().1, ["child:g0:clicked"])
  // Parent re-renders with a NEW on_emit closure (generation 1); the bound
  // child instance must receive the updated handler, not the mount-time one.
  tree.send("bump")
  let rerendered = tree.render()
  assert_true(wb_fire_first_button(rerendered))
  assert_eq(tree.model().1, ["child:g0:clicked", "child:g1:clicked"])
  tree.dispose()
}
