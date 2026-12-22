///|
/// Owned reactive signal and subtree mounting primitives for `opraying/ui`
/// (moved from `UiKitReactive` under Component Authoring Spec v12 §0.8).

///|
/// Create a `@Reactive.Signal[T]` attached to the active reactive `Owner` on
/// `Graph::default_graph()` (unlike `@Reactive.Signal::new`, which creates an
/// unowned signal that never disposes when its enclosing scope cleans up).
pub fn[T : Eq] owned_signal(value : T) -> @Reactive.Signal[T] {
  @Reactive.Graph::default_graph().signal(value)
}

///|
/// Create a `@Reactive.Signal[T]` attached to the active reactive `Owner` on
/// `Graph::default_graph()` using custom equality `same`.
pub fn[T] owned_signal_with(
  value : T,
  same~ : (T, T) -> Bool,
) -> @Reactive.Signal[T] {
  @Reactive.Graph::default_graph().signal_with(value, same~)
}

///|
/// A message on its way out of a region, its type left to who mounted it:
/// `send` puts it where the `on_emit` of the same `reactive_dyn` call reads it.
priv struct RegionEmit {
  send : () -> Unit
}

///|
priv enum RegionMsg {
  Tick
  Emit(RegionEmit)
}

///|
/// What a parent render hands to a region.
priv struct RegionProps {
  render : () -> ViewNode[RegionEmit, NoEnv]
  /// Made by a render that has something new to say (see `fresh_render`).
  fresh : Bool
}

///|
/// The mounted side of a region.
priv struct Region {
  mut render : () -> ViewNode[RegionEmit, NoEnv]
  mut node : ViewNode[RegionEmit, NoEnv]?
  /// Tracks what `render` read (once subscribed), or just owns what it made.
  mut owner : @Reactive.Owner?
  /// Set while the region is subscribed: asks for another view.
  mut tick : (() -> Unit)?
}

///|
fn Region::stop(self : Region) -> Unit {
  if self.owner is Some(o) {
    self.owner = None
    o.dispose()
  }
  self.node = None
}

///|
/// Render, and again whenever a signal it read changes. The effect belongs to
/// the region, not to the parent render it may have been started in.
fn Region::run(self : Region) -> Unit {
  self.stop()
  // Rendering is always news to the regions inside.
  let render = fn() {
    let outer = fresh_render.val
    fresh_render.val = true
    let node = (self.render)()
    fresh_render.val = outer
    node
  }
  let graph = @Reactive.Graph::default_graph()
  let first = Ref(true)
  let (owner, _) = graph.root(fn() {
    if self.tick is None {
      self.node = Some(graph.untrack(render))
      return
    }
    // A render effect runs right here, also inside another one's update; a user
    // effect would leave this view empty until later.
    ignore(
      graph.render_effect(fn() {
        self.node = Some(render())
        if first.val {
          first.val = false
        } else if self.tick is Some(tick) {
          graph.unowned(tick)
        }
      }),
    )
  })
  self.owner = Some(owner)
}

///|
/// One definition for all regions. A parent render then recognises the region
/// it mounted before and passes its new closure on; a definition per call would
/// leave the region with the closure, and everything it captured, of the first
/// render.
let region_comp : UiEmitComp[
  RegionProps,
  (Region, Int32),
  RegionMsg,
  RegionEmit,
  NoEnv,
] = {
  ..UiEmitComp::make(
    "ReactiveDyn",
    init=fn(ctx) {
      ctx.set(
        (
          { render: ctx.props().render, node: None, owner: None, tick: None, },
          0,
        ),
      )
    },
    update=fn(ctx, msg) {
      match msg {
        Tick => {
          let (region, n) = ctx.model()
          ctx.set((region, n + 1))
        }
        Emit(e) => ctx.emit(e)
      }
    },
    subscriptions=fn(model, _) {
      let region = model.0
      [
        SubItem::make_sync("region", fn(emit) {
          region.tick = Some(fn() { emit(Tick) })
          region.run()
          fn() {
            region.tick = None
            region.stop()
          }
        }),
      ]
    },
    view=fn(ctx, model) {
      let region = model.0
      let render = ctx.props().render
      if !physical_equal(render, region.render) {
        region.render = render
        region.run()
      } else if region.node is None {
        region.run()
      }
      match region.node {
        Some(n) => n.map(fn(e) { Emit(e) })
        None => ViewNode::empty()
      }
    },
  ),
  accepts: Some(fn(p) { p.fresh }),
}

///|
/// Re-render a `ViewNode[Msg, R]` subtree whenever any `@Reactive.Signal`
/// read by `render()` changes. When the component or region around it changes, it
/// goes on with the new `render`; the nodes and the state of components in it
/// stay.
///
/// Signals made in a render around it are made anew with each of its renders:
/// keep state in the model, or in `reactive_scoped`.
pub fn[Msg, R] reactive_dyn(
  render : () -> ViewNode[Msg, R],
  key~ : String = "dyn",
) -> ViewNode[Msg, R] {
  let out : Ref[Msg?] = Ref(None)
  let props : RegionProps = {
    render: fn() {
      let node = render().map(fn(m) { { send: fn() { out.val = Some(m) }, } })
      ViewNode::from_vnode(node.to_vnode())
    },
    fresh: fresh_render.val,
  }
  ViewCtx::make(())
  .child_on(
    region_comp,
    props,
    on_emit=fn(e) {
      (e.send)()
      let m = out.val
      out.val = None
      m
    },
    key~,
  )
  .relax()
}

///|
/// Mount `build()` once under an owned `@Reactive.Owner` on
/// `Graph::default_graph()` tied to this component's mount lifetime.
/// When unmounted, `owner.dispose()` disposes every `owned_signal` created
/// inside `build()`.
pub fn[Msg, R] reactive_scoped(
  build : () -> ViewNode[Msg, R],
  key~ : String = "scoped",
) -> ViewNode[Msg, R] {
  let owner_ref : Ref[@Reactive.Owner?] = { val: None, }
  let built_ref : Ref[ViewNode[Msg, R]?] = { val: None, }
  let ensure_built = fn() -> ViewNode[Msg, R] {
    match built_ref.val {
      Some(n) => n
      None => {
        let (owner, node) = @Reactive.Graph::default_graph().root(fn() {
          @Reactive.Graph::default_graph().untrack(build)
        })
        owner_ref.val = Some(owner)
        built_ref.val = Some(node)
        node
      }
    }
  }
  let comp : UiEmitComp[Unit, Int32, Msg, Msg, R] = UiEmitComp::make(
    "ReactiveScoped",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.emit(msg) },
    subscriptions=fn(_, _) {
      [
        SubItem::make_sync("rx-scope-" + key, fn(_) {
          ignore(ensure_built())
          fn() {
            built_ref.val = None
            match owner_ref.val {
              Some(o) => {
                o.dispose()
                owner_ref.val = None
              }
              None => ()
            }
          }
        }),
      ]
    },
    view=fn(_, _) { ensure_built() },
  )
  ViewCtx::make(()).child_on(comp, (), on_emit=fn(m) { Some(m) }, key~)
}

///|
/// Conditionally mount `render()` only while `cond()` evaluates to `true`.
pub fn[Msg, R] reactive_show(
  cond : () -> Bool,
  render : () -> ViewNode[Msg, R],
  key~ : String = "show",
) -> ViewNode[Msg, R] {
  reactive_dyn(fn() { if cond() { render() } else { ViewNode::empty() } }, key~)
}
