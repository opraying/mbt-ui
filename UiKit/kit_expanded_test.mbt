///|
test "CalendarDate math, month grid, keyboard day nav, and range_calendar" {
  assert_true(@UiKit.CalendarDate::is_leap_year(2024))
  assert_false(@UiKit.CalendarDate::is_leap_year(2025))
  assert_eq(@UiKit.CalendarDate::days_in_month(2024, 2), 29)
  assert_eq(@UiKit.CalendarDate::days_in_month(2025, 2), 28)

  let d = @UiKit.CalendarDate::make(2026, 3, 31)
  assert_eq(d.format_iso(), "2026-03-31")
  assert_eq(@UiKit.CalendarDate::parse_iso("2026-03-31"), Some(d))
  assert_eq(@UiKit.CalendarDate::parse_iso("2026-02-30"), None)
  // Adding 1 month to Mar 31 clamps to Apr 30
  assert_eq(d.add_months(1), @UiKit.CalendarDate::make(2026, 4, 30))
  assert_eq(d.add_days(1), @UiKit.CalendarDate::make(2026, 4, 1))

  let grid = @UiKit.calendar_month_grid(year=2026, month=12, week_starts_on=0)
  assert_true(grid.length() >= 4 && grid.length() <= 6)
  assert_eq(grid[0].length(), 7)

  let nav_right = @UiKit.calendar_next_day(d, "ArrowRight")
  assert_eq(nav_right, Some(@UiKit.CalendarDate::make(2026, 4, 1)))
  let nav_down = @UiKit.calendar_next_day(d, "ArrowDown")
  assert_eq(nav_down, Some(@UiKit.CalendarDate::make(2026, 4, 7)))

  let r0 : @UiKit.DateRange = { start: None, end: None, }
  let r1 = @UiKit.range_calendar_select(
    r0,
    @UiKit.CalendarDate::make(2026, 5, 20),
  )
  assert_eq(r1.start, Some(@UiKit.CalendarDate::make(2026, 5, 20)))
  assert_eq(r1.end, None)
  // Reversed click swaps start/end automatically
  let r2 = @UiKit.range_calendar_select(
    r1,
    @UiKit.CalendarDate::make(2026, 5, 10),
  )
  assert_eq(r2.start, Some(@UiKit.CalendarDate::make(2026, 5, 10)))
  assert_eq(r2.end, Some(@UiKit.CalendarDate::make(2026, 5, 20)))

  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let cal_node : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.calendar(
    h,
    year=2026,
    month=5,
    selected=@UiKit.CalendarDate::make(2026, 5, 10),
    on_select=fn(x) { "sel:" + x.format_iso() },
    on_focus_change=fn(x) { "foc:" + x.format_iso() },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.prev_month(h.el("button")).text_child("<"),
        parts.next_month(h.el("button")).text_child(">"),
        parts
        .grid(h.el("div"))
        .children([
          parts
          .day(h.el("button"), @UiKit.CalendarDate::make(2026, 5, 10))
          .text_child("10"),
        ]),
      ])
    },
  )
  assert_true(cal_node.text_of().contains("10"))

  let rcal_node : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.range_calendar(
    h,
    year=2026,
    month=5,
    range=r2,
    on_range_change=fn(_) { "range" },
    on_focus_change=fn(_) { "focus" },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts
        .grid(h.el("div"))
        .children([
          parts
          .day(h.el("button"), @UiKit.CalendarDate::make(2026, 5, 15))
          .text_child("15"),
        ]),
      ])
    },
  )
  assert_true(rcal_node.text_of().contains("15"))
}

///|
test "DateField, NumberField step/clamp/hold, and OTPField paste/backspace" {
  let st0 = @UiKit.NumberFieldState::make(5.0, step=2.5, min=0.0, max=10.0)
  let st1 = st0.start_hold(1.0)
  assert_true(st1.is_holding())
  assert_eq(st1.value(), 7.5)
  let st2 = st1.tick_hold().tick_hold().stop_hold()
  assert_false(st2.is_holding())
  assert_eq(st2.value(), 10.0)
  let st3 = st2.step_down(multiplier=5.0)
  assert_eq(st3.value(), 0.0)

  let (otp1, idx1) = @UiKit.otp_apply_input("", 0, "12a34b", 6)
  assert_eq(otp1, "1234")
  assert_eq(idx1, 4)
  let (otp2, idx2) = @UiKit.otp_backspace(otp1, 3)
  assert_eq(otp2, "123")
  assert_eq(idx2, 2)

  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let df : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.date_field(
    h,
    value=@UiKit.CalendarDate::make(2026, 6, 15),
    on_change=fn(d) { d.format_iso() },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.year(h.el("span")).text_child("2026"),
        parts.month(h.el("span")).text_child("06"),
        parts.day(h.el("span")).text_child("15"),
      ])
    },
  )
  assert_eq(df.text_of(), "20260615")

  let nf : @Ui.ViewNode[Double, @Ui.NoEnv] = @UiKit.number_field(
    h,
    value=5.0,
    min=0.0,
    max=10.0,
    on_change=fn(v) { v },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.decrement(h.el("button")).text_child("-"),
        parts.input(h.el("input")).to_node(),
        parts.increment(h.el("button")).text_child("+"),
      ])
    },
  )
  assert_eq(nf.text_of(), "-+")

  let of : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.otp_field(
    h,
    value="12",
    length=4,
    on_change=fn(v) { v },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.slot(h.el("input"), 0).to_node(),
        parts.slot(h.el("input"), 1).to_node(),
      ])
    },
  )
  ignore(of)
}

///|
test "DismissalStack, Drawer, Toggle, ToggleGroup, Toolbar, CheckboxGroup" {
  let ds0 = @UiKit.DismissalStack::empty()
    .push("dialog-1")
    .push("popover-1", close_on_outside=true)
  assert_eq(ds0.depth(), 2)
  assert_eq(ds0.top(), Some("popover-1"))
  let (ds1, dismissed1) = ds0.handle_outside_click("dialog-1")
  assert_eq(dismissed1, Some("popover-1"))
  assert_eq(ds1.top(), Some("dialog-1"))
  let (ds2, dismissed2) = ds1.handle_escape()
  assert_eq(dismissed2, Some("dialog-1"))
  assert_eq(ds2.depth(), 0)

  assert_true(@UiKit.drawer_should_dismiss(@UiKit.Right, 64.0, 2.0))
  assert_false(@UiKit.drawer_should_dismiss(@UiKit.Right, -64.0, 2.0))
  assert_true(@UiKit.drawer_should_dismiss(@UiKit.Bottom, 0.0, 72.0))

  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let dr : @Ui.ViewNode[Bool, @Ui.NoEnv] = @UiKit.drawer(
    h,
    open=true,
    side=@UiKit.Left,
    on_open_change=fn(b) { b },
    view=fn(parts) {
      let portal = match parts.portal(h.el("div")) {
        Some(p) =>
          p.children([
            parts.backdrop(h.el("div")).to_node(),
            parts
            .popup(h.el("div"))
            .children([
              parts.title(h.el("h2")).text_child("Menu"),
              parts.description(h.el("p")).text_child("Nav"),
              parts.close(h.el("button")).text_child("Close"),
            ]),
          ])
        None => @Ui.ViewNode::empty()
      }
      @Ui.ViewNode::fragment([
        parts.trigger(h.el("button")).text_child("Open"),
        portal,
      ])
    },
  )
  assert_true(dr.text_of().contains("Menu"))

  let tg : @Ui.ViewNode[Bool, @Ui.NoEnv] = @UiKit.toggle(
    h,
    pressed=true,
    on_pressed_change=fn(b) { b },
    view=fn(parts) { parts.root(h.el("button")).text_child("Bold") },
  )
  assert_eq(tg.text_of(), "Bold")

  let tgrp : @Ui.ViewNode[Array[String], @Ui.NoEnv] = @UiKit.toggle_group(
    h,
    values=["left"],
    items=[("left", false), ("center", false), ("right", true)],
    on_change=fn(xs) { xs },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.item(h.el("button"), "left").text_child("L"),
        parts.item(h.el("button"), "center").text_child("C"),
      ])
    },
  )
  assert_eq(tgrp.text_of(), "LC")

  let tb : @Ui.ViewNode[Int32, @Ui.NoEnv] = @UiKit.toolbar(
    h,
    items=[("cut", false), ("copy", false)],
    active_index=0,
    on_active_change=fn(i) { i },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.item(h.el("button"), 0).text_child("Cut"),
        parts.separator(h.el("div")).to_node(),
        parts.item(h.el("button"), 1).text_child("Copy"),
      ])
    },
  )
  assert_eq(tb.text_of(), "CutCopy")

  let cg : @Ui.ViewNode[Array[String], @Ui.NoEnv] = @UiKit.checkbox_group(
    h,
    values=["a"],
    on_change=fn(xs) { xs },
    view=fn(parts) {
      parts
      .root(h.el("div"))
      .children([
        parts.item(h.el("button"), "a").text_child("A"),
        parts.item(h.el("button"), "b").text_child("B"),
      ])
    },
  )
  assert_eq(cg.text_of(), "AB")
}

///|
test "SortableList, ToastQueueState, Avatar, Meter, Separator, and Virtualizer-backed virtual_list" {
  // SortableList drag + keyboard reorder
  let sl0 = @UiKit.SortableListState::make(["a", "b", "c"])
  let sl1 = sl0.start_drag(0).drag_over(2).drop()
  assert_eq(sl1.items(), ["b", "c", "a"])
  let (sl2, h1) = sl1.handle_key(2, " ")
  assert_true(h1)
  assert_eq(sl2.keyboard_grabbed(), Some(2))
  let (sl3, h2) = sl2.handle_key(2, "ArrowUp")
  assert_true(h2)
  assert_eq(sl3.items(), ["b", "a", "c"])

  // ToastQueueState queue + auto-dismiss + pause/resume + swipe
  let (tq1, id1) = @UiKit.ToastQueueState::empty(max_visible=2).enqueue(
    "One",
    duration_ms=1000L,
    now_ms=0L,
  )
  let (tq2, id2) = tq1.enqueue("Two", duration_ms=2000L, now_ms=100L)
  let (tq3, _id3) = tq2.enqueue("Three", duration_ms=1000L, now_ms=200L)
  assert_eq(tq3.visible().length(), 2)
  assert_eq(tq3.queued_count(), 1)
  // Pause at 500ms, resume at 1500ms -> id1 deadline shifts by +1000ms (expires at 2000ms)
  let tq_paused = tq3.pause_all(now_ms=500L)
  let (tq_still, exp0) = tq_paused.tick(1200L)
  assert_eq(exp0.length(), 0)
  let tq_resumed = tq_still.resume_all(now_ms=1500L)
  let (tq_after_tick, exp1) = tq_resumed.tick(2000L)
  assert_eq(exp1, [id1])
  assert_eq(tq_after_tick.queued_count(), 0)
  assert_eq(tq_after_tick.visible().length(), 2)
  let tq_swiped = tq_after_tick.dismiss_by_swipe(id2, 80.0, 0.0, now_ms=2100L)
  assert_eq(tq_swiped.visible().length(), 1)

  // Avatar, Meter, Separator, and Virtualizer-backed virtual_list
  let h : @Ui.ViewCtx[Unit] = @Ui.ViewCtx::make(())
  let img_was_none = Ref(false)
  let av : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKit.avatar(
    h,
    status=@UiKit.Error,
    src="https://example.com/a.png",
    alt="Alice",
    view=fn(parts) {
      let fb = match parts.fallback(h.el("span")) {
        Some(el) => el.text_child("AL")
        None => @Ui.ViewNode::empty()
      }
      img_was_none.val = parts.image(h.el("img")) is None
      parts.root(h.el("div")).children([fb])
    },
  )
  assert_true(img_was_none.val)
  assert_eq(av.text_of(), "AL")

  let meter_pct = Ref(0.0)
  let mt : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKit.meter(
    h,
    value=75.0,
    min=0.0,
    max=100.0,
    low=20.0,
    high=80.0,
    optimum=50.0,
    view=fn(parts) {
      meter_pct.val = parts.percent()
      parts.root(h.el("div")).children([parts.indicator(h.el("div")).to_node()])
    },
  )
  assert_eq(meter_pct.val, 75.0)
  ignore(mt)

  let sep : @Ui.ViewNode[Unit, @Ui.NoEnv] = @UiKit.separator(
    h,
    orientation="vertical",
    view=fn(parts) { parts.root(h.el("div")).to_node() },
  )
  ignore(sep)

  let vprops = @Ui.VirtualizerProps::make(
    count=50,
    item_size=40.0,
    overscan=1,
    sticky=[0],
  )
  let vmodel = @Ui.Virtualizer::update(
      @Ui.Virtualizer::init(vprops),
      vprops,
      @Ui.MovedViewport(
        start=400.0,
        height=120.0,
        anchor=None,
        at_start=false,
        at_end=false,
        overflowing=true,
        length=2000.0,
        scrolled=None,
      ),
    ).model
  let saw_sticky_0 = Ref(false)
  let pinned_ref : Ref[Int32?] = Ref(None)
  let vlist : @Ui.ViewNode[@Ui.VirtualizerMsg, @Ui.NoEnv] = @UiKit.virtual_list(
    h,
    model=vmodel,
    props=vprops,
    on_msg=fn(m) { m },
    view=fn(parts) {
      saw_sticky_0.val = parts.items().contains(0)
      pinned_ref.val = parts.plan().pinned_sticky
      let rows : Array[@Ui.ViewNode[@Ui.VirtualizerMsg, @Ui.NoEnv]] = []
      rows.push(parts.leading_spacer(h.el("div")).to_node())
      for idx in parts.items() {
        match parts.gap_spacer(h.el("div"), idx) {
          Some(g) => rows.push(g.to_node())
          None => ()
        }
        rows.push(
          parts.item(h.el("div"), idx).text_child("row-" + idx.to_string()),
        )
      }
      rows.push(parts.trailing_spacer(h.el("div")).to_node())
      parts
      .viewport(h.el("div"))
      .children([parts.content(h.el("div")).children(rows[:])])
    },
  )
  assert_true(saw_sticky_0.val)
  assert_eq(pinned_ref.val, Some(0))
  assert_true(vlist.text_of().contains("row-0"))
  assert_true(vlist.text_of().contains("row-10"))
}
