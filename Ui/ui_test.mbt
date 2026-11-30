///|
#derive(Eq, Debug)
enum TestRoute {
  Home
  Item(String)
}

///|
#derive(Eq, Debug)
suberror TestApiErr {
  Boom(String)
}

///|
test "opraying/ui scaffold version" {
  assert_eq(@Ui.version(), "0.1.0")
}

///|
test "SlotKey pack and unpack is zero-FFI type safe" {
  let k_int : @Ui.SlotKey[Int32] = @Ui.SlotKey::new()
  let k_str : @Ui.SlotKey[String] = @Ui.SlotKey::new()
  let d = k_int.pack(42)
  assert_eq(k_int.unpack(d), Some(42))
  assert_eq(k_str.unpack(d), None)
}

///|
test "Signal graph batch, memo, and Signal::select prune redundant wakes" {
  let g = @Ui.Graph::new()
  let s = g.signal((1, "a"))
  let m = g.memo(fn() { s.get().0 * 10 })
  let wakes = Ref(0)
  let _eff = g.with_owner(fn(_) {
    g.effect(fn() {
      let _ = s.select(fn(pair) { pair.0 })
      wakes.val += 1
    })
  })
  assert_eq(m.get(), 10)
  assert_eq(wakes.val, 1)
  // Changing only the second tuple element must NOT wake the `.0` projection.
  ignore(s.set((1, "b")))
  assert_eq(wakes.val, 1)
  // Changing the first element wakes both memo and select observer.
  g.batch(fn() {
    ignore(s.set((2, "b")))
    ignore(s.set((3, "c")))
  })
  assert_eq(m.get(), 30)
  assert_eq(wakes.val, 2)
}

///|
test "TypedRoutes round-trips and parses params, query, and hash" {
  let routes = @Ui.TypedRoutes::make(
    [
      ("Home", @Ui.UiRoute::make("/")),
      ("Item", @Ui.UiRoute::make("/items/:id", param_names=["id"])),
    ],
    decode=fn(m) {
      match m.tag() {
        "Home" => Some(Home)
        "Item" =>
          match m.param("id") {
            Some(id) => Some(Item(id))
            None => None
          }
        _ => None
      }
    },
    encode=fn(r) {
      match r {
        Home => @Ui.MatchedRoute::make("Home")
        Item(id) => @Ui.MatchedRoute::make("Item", params=[("id", id)])
      }
    },
  )
  assert_eq(routes.parse("/"), Some(Home))
  assert_eq(routes.parse("/items/42?tab=info#top"), Some(Item("42")))
  assert_eq(routes.parse("/unknown"), None)
  assert_eq(routes.print(Item("42")), "/items/42")
}

///|
test "FormValidator validates OnBlur and OnSubmit and derives JSON" {
  let v = @Ui.FormValidator::make_strings(
    [
      @Ui.form_field("title", required="Required", rules=[
        @Ui.FormRule::min_length(3, message="Min 3"),
      ]),
    ],
    mode=@Ui.ValidationMode::OnBlur,
  )
  let s0 = v.init()
  assert_eq(v.field_view(s0, "title"), @Ui.NotValidated(""))
  let s1 = v.change(s0, "title", "ab")
  assert_eq(v.field_view(s1, "title"), @Ui.NotValidated("ab"))
  let s2 = v.blur(s1, "title")
  assert_eq(v.field_view(s2, "title"), @Ui.Invalid("ab", ["Min 3"]))
  let s3 = v.change(s2, "title", "Ship UI")
  let (_, ok) = v.submit(s3)
  assert_true(ok)
  let codec : @Ui.Codec[@Ui.FormState] = @Ui.Codec::json()
  let roundtrip = codec.decode(codec.encode(s3)) catch { _ => abort("json") }
  assert_eq(roundtrip, s3)
}

///|
async test "MountedTree runs async CmdService, invalidates BoundQuery, and receives PubSub" {
  let fetches = Ref(0)
  let items = Ref(["one"])
  let hub : @Ui.PubSub[Int32] = @Ui.PubSub::unbounded()
  let list_q : @Ui.BoundQuery[Unit, Array[String], TestApiErr] = @Ui.BoundQuery::make(
    "items/list",
    _ => {
      @async.pause()
      fetches.val += 1
      items.val.copy()
    },
    value_codec=@Ui.Codec::json(),
  )
  let add_svc : @Ui.CmdService[String, String, TestApiErr, @Ui.Provided[Unit]] = @Ui.CmdService::make(
    "items/add",
    invalidates=fn(_) { [list_q.target()] },
  )
  let list_slot = list_q.slot("list", fn(_, _) { Some(()) })
  let comp : @Ui.UiComp[Unit, Int32, String, @Ui.Provided[Unit]] = @Ui.UiComp::make(
    "Items",
    queries=[list_slot.decl()],
    subscriptions=fn(_, _) {
      [
        @Ui.SubItem::from_pubsub("pushes", hub, fn(n) {
          "push:" + n.to_string()
        }),
      ]
    },
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) {
      if msg.has_prefix("add:") {
        let name = msg[4:].to_owned()
        ctx.run_one(
          add_svc.issue_match(name, on_success=fn(s) { "added:" + s }, on_failure=fn(
            _,
          ) {
            "err"
          }),
        )
      } else {
        ctx.set(ctx.model() + 1)
      }
    },
    view=fn(h, count) {
      let body = match list_slot.read(h).view() {
        @Ui.Success(xs) => xs.join(",")
        _ => "loading"
      }
      h.el("div").text_child("\{count}:\{body}")
    },
  )
  let provided = comp
    .provide(
      add_svc.to_layer(name => {
        @async.pause()
        if name == "bad" {
          raise Boom("bad")
        }
        items.val.push(name)
        ignore(hub.publish(1))
        name
      }),
    )
    .provide_query(list_q)
  let rt = @Ui.RuntimeContext::new()
  let tree = @Ui.MountedTree::mount(provided, (), rt)
  tree.settle()
  assert_eq(fetches.val, 1)
  tree.send("add:two")
  tree.settle()
  assert_eq(fetches.val, 2)
  assert_eq(tree.model(), 2)
  tree.dispose()
}
