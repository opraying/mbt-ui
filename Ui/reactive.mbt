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
priv enum ReactiveSlotMsg[Msg] {
  Tick
  Emit(Msg)
}

///|
/// Re-render a `ViewNode[Msg, R]` subtree whenever any `@Reactive.Signal`
/// read by `render()` changes.
pub fn[Msg, R] reactive_dyn(
  render : () -> ViewNode[Msg, R],
  key~ : String = "dyn",
) -> ViewNode[Msg, R] {
  let latest : Ref[ViewNode[Msg, R]?] = { val: None, }
  let view_owner : Ref[@Reactive.Owner?] = { val: None, }
  let comp : UiEmitComp[Unit, Int32, ReactiveSlotMsg[Msg], Msg, R] = UiEmitComp::make(
    "ReactiveDyn",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      match msg {
        Tick => ctx.set(ctx.model() + 1)
        Emit(m) => ctx.emit(m)
      }
    },
    subscriptions=fn(_, _) {
      [
        SubItem::make_sync("rx-" + key, fn(emit) {
          let first : Ref[Bool] = { val: true, }
          let owner = @Reactive.create_effect(fn() {
            latest.val = Some(render())
            if first.val {
              first.val = false
            } else {
              @Reactive.Graph::default_graph().unowned(fn() {
                emit(ReactiveSlotMsg::Tick)
              })
            }
          })
          fn() {
            owner.dispose()
            match view_owner.val {
              Some(vo) => {
                vo.dispose()
                view_owner.val = None
              }
              None => ()
            }
            latest.val = None
          }
        }),
      ]
    },
    view=fn(_, _) {
      let node = match latest.val {
        Some(n) => n
        None => {
          match view_owner.val {
            Some(vo) => {
              vo.dispose()
              view_owner.val = None
            }
            None => ()
          }
          let (vo, n) = @Reactive.Graph::default_graph().root(fn() {
            @Reactive.Graph::default_graph().untrack(render)
          })
          view_owner.val = Some(vo)
          latest.val = Some(n)
          n
        }
      }
      node.map(fn(m) { ReactiveSlotMsg::Emit(m) })
    },
  )
  ViewCtx::make(()).child_on(comp, (), on_emit=fn(m) { Some(m) }, key~)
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
