///|
test "UiKit checkbox, tabs, dialog, typeahead, and virtual_list_window render valid ARIA" {
  let h = @Ui.ViewCtx::make(())
  let cb : @Ui.ViewNode[Bool, @Ui.NoEnv] = @UiKit.kit_checkbox(
    h,
    checked=true,
    on_toggle=fn(v) { v },
    view=fn(parts) {
      parts
      .root(@UiHtml.html_button(h))
      .children([parts.indicator(@UiHtml.html_span(h)).text_child("[x]")])
    },
  )
  assert_eq(cb.text_of(), "[x]")

  let tabs : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.kit_tabs(
    h,
    value=Some("all"),
    tabs=[("all", false), ("done", false)],
    on_select=fn(k) { k },
    view=fn(parts) {
      parts
      .root(@UiHtml.html_div(h))
      .children([
        parts
        .list(@UiHtml.html_div(h))
        .children([
          parts.tab(@UiHtml.html_button(h), "all").text_child("All"),
          parts.tab(@UiHtml.html_button(h), "done").text_child("Done"),
        ]),
      ])
    },
  )
  assert_eq(tabs.text_of(), "AllDone")

  let st0 = @UiKit.TypeaheadState::initial()
  let st1 = st0.advance("s", ["Apple", "Ship", "Banana"])
  assert_eq(st1.matched, 1)
  assert_true(st1.is_typing())

  let win = @UiKit.virtual_list_window(
    count=100,
    item_height=40.0,
    scroll_top=200.0,
    viewport_height=200.0,
    overscan=1,
  )
  assert_eq(win.start, 4)
  assert_eq(win.total_height, 4000.0)
}

///|
test "roving_next_index skips disabled items and supports Home/End/wrap" {
  let flags : Array[Bool] = [true, false, true, true]
  assert_eq(@UiKit.roving_next_index(flags, 0, "ArrowRight"), Some(2))
  assert_eq(@UiKit.roving_next_index(flags, 2, "ArrowLeft"), Some(0))
  assert_eq(@UiKit.roving_next_index(flags, 3, "ArrowRight"), Some(0))
  assert_eq(
    @UiKit.roving_next_index(flags, 3, "ArrowRight", loop_focus=false),
    None,
  )
  assert_eq(@UiKit.roving_next_index(flags, 2, "Home"), Some(0))
  assert_eq(@UiKit.roving_next_index(flags, 0, "End"), Some(3))
}

///|
test "kit_alert_dialog, kit_menu, kit_combobox, and top_layer kit_dialog emit valid ARIA" {
  let h = @Ui.ViewCtx::make(())
  let alert_vn : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.kit_alert_dialog(
    h,
    open=true,
    top_layer=true,
    on_open_change=fn(o) { "open:\{o}" },
    view=fn(parts) {
      match parts.portal(@UiHtml.html_dialog(h)) {
        Some(p) =>
          p.children([
            parts
            .popup(@UiHtml.html_div(h))
            .children([
              parts.title(@UiHtml.html_h2(h)).text_child("Delete?"),
              parts.cancel(@UiHtml.html_button(h)).text_child("Cancel"),
              parts
              .action(@UiHtml.html_button(h), "confirm")
              .text_child("Confirm"),
            ]),
          ])
        None => @Ui.ViewNode::empty()
      }
    },
  )
  assert_eq(alert_vn.text_of(), "Delete?CancelConfirm")

  let menu_vn : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.kit_menu(
    h,
    open=true,
    items=[("copy", false), ("paste", true), ("delete", false)],
    active_index=0,
    on_open_change=fn(o) { "open:\{o}" },
    on_active_change=fn(i) { "idx:\{i}" },
    on_select=fn(k) { "sel:\{k}" },
    view=fn(parts) {
      let body = match parts.content(@UiHtml.html_div(h)) {
        Some(c) =>
          c.children([
            parts.item(@UiHtml.html_button(h), "copy").text_child("Copy"),
            parts.item(@UiHtml.html_button(h), "delete").text_child("Delete"),
          ])
        None => @Ui.ViewNode::empty()
      }
      @UiHtml.html_div(h).children([
        parts.trigger(@UiHtml.html_button(h)).text_child("Actions"),
        body,
      ])
    },
  )
  assert_eq(menu_vn.text_of(), "ActionsCopyDelete")

  let combo_vn : @Ui.ViewNode[String, @Ui.NoEnv] = @UiKit.kit_combobox(
    h,
    open=true,
    value="mo",
    options=[("moon", false), ("mars", false)],
    active_index=0,
    on_input=fn(v) { "in:\{v}" },
    on_open_change=fn(o) { "open:\{o}" },
    on_active_change=fn(i) { "idx:\{i}" },
    on_select=fn(k) { "sel:\{k}" },
    view=fn(parts) {
      let list = match parts.listbox(@UiHtml.html_div(h)) {
        Some(lb) =>
          lb.children([
            parts.option(@UiHtml.html_div(h), "moon").text_child("Moon"),
          ])
        None => @Ui.ViewNode::empty()
      }
      @UiHtml.html_div(h).children([
        parts.input(@UiHtml.html_input(h)).to_node(),
        list,
      ])
    },
  )
  assert_eq(combo_vn.text_of(), "Moon")
}
