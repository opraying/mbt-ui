///|
#derive(Eq, Debug, ToJson, @json.FromJson)
struct CounterModel {
  count : Int32
  label : String
}

///|
test "UiHtml SSR escapes HTML, renders void elements, and dehydrates model" {
  let comp : @Ui.UiComp[String, CounterModel, Unit, @Ui.NoEnv] = @UiHtml.html_component(
    "Counter",
    model_codec=@Ui.Codec::json(),
    init=fn(ctx) { ctx.set({ count: 3, label: ctx.props(), }) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    view=fn(h, m) {
      @UiHtml.html_div(h)
      .class_name(@UiHtml.join_class_names(["card", " ", "active"]))
      .children([
        @UiHtml.html_h1(h).text_child(m.label),
        @UiHtml.html_input(h)
        .attr("name", "q")
        .prop_str("value", "<script>")
        .to_node(),
        @UiHtml.html_button(h)
        .bool_attr("disabled", true)
        .text_child("\{m.count}"),
      ])
    },
  )
  let ssr = @UiHtml.render_to_html_sync(comp, "A & <B>", head=[
    @Ui.head_title("Hello <World>"),
  ])
  assert_true(ssr.html().contains("A &amp; &lt;B&gt;"))
  assert_true(ssr.html().contains("class=\"card active\""))
  assert_true(ssr.html().contains("value=\"&lt;script&gt;\""))
  assert_true(ssr.html().contains("disabled"))
  assert_true(ssr.head_html().contains("<title>Hello &lt;World&gt;</title>"))
  assert_true(ssr.serialize_state().contains("\"count\":3"))
  assert_false(ssr.hydration_script_tag().contains("<script>\""))
}
