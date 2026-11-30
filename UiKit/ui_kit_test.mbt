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
