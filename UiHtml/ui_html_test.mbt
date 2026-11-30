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

///|
test "parse_rect_wire parses DOMRect wire strings and rejects malformed values" {
  assert_eq(
    @UiHtml.parse_rect_wire("10.5,20,300,40.25"),
    Some({ x: 10.5, y: 20.0, width: 300.0, height: 40.25, }),
  )
  assert_eq(@UiHtml.parse_rect_wire("none"), None)
  assert_eq(@UiHtml.parse_rect_wire(""), None)
  assert_eq(@UiHtml.parse_rect_wire("1,2,3"), None)
}

///|
test "markdown_is_allowed_url blocks XSS schemes and markdown_to_view renders safely" {
  assert_true(@UiHtml.markdown_is_allowed_url("https://example.com/docs"))
  assert_true(@UiHtml.markdown_is_allowed_url("mailto:hi@example.com"))
  assert_true(@UiHtml.markdown_is_allowed_url("/tasks/1"))
  assert_true(@UiHtml.markdown_is_allowed_url("#section"))
  assert_false(@UiHtml.markdown_is_allowed_url("javascript:alert(1)"))
  assert_false(@UiHtml.markdown_is_allowed_url("  JaVaScRiPt:alert(1)"))
  assert_false(@UiHtml.markdown_is_allowed_url("data:text/html,<script>"))
  assert_false(@UiHtml.markdown_is_allowed_url("vbscript:msgbox(1)"))
  let md =
    #|# Title
    #|
    #|Hello **bold**, *italic*, `code`, [safe](https://example.com), [bad](javascript:alert(1)).
    #|
    #|- one
    #|- two
    #|
    #|```mbt
    #|let x = "<tag>"
    #|```
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @UiHtml.html_component(
    "MdDoc",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_h, _) { @UiHtml.markdown_to_view(md, class_name="prose") },
  )
  let ssr = @UiHtml.render_to_html_sync(comp, ())
  let html = ssr.html()
  assert_true(html.contains("<div class=\"prose\">"))
  assert_true(html.contains("<h1>Title</h1>"))
  assert_true(html.contains("<strong>bold</strong>"))
  assert_true(html.contains("<em>italic</em>"))
  assert_true(html.contains("<code>code</code>"))
  assert_true(html.contains("<a href=\"https://example.com\">safe</a>"))
  assert_false(html.contains("javascript:"))
  assert_true(html.contains("<span>bad</span>"))
  assert_true(html.contains("<ul><li>one</li><li>two</li></ul>"))
  assert_true(
    html.contains("<code class=\"language-mbt\">let x = \"&lt;tag&gt;\"</code>"),
  )
}

///|
test "UiHtml table and SVG builders render expected tags" {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @UiHtml.html_component(
    "TableSvg",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(h, _) {
      @UiHtml.html_div(h).children([
        @UiHtml.html_table(h).children([
          @UiHtml.html_thead(h).children([
            @UiHtml.html_tr(h).children([@UiHtml.html_th(h).text_child("Name")]),
          ]),
          @UiHtml.html_tbody(h).children([
            @UiHtml.html_tr(h).children([@UiHtml.html_td(h).text_child("Moon")]),
          ]),
        ]),
        @UiHtml.html_svg(h)
        .attr("viewBox", "0 0 10 10")
        .children([@UiHtml.html_path(h).attr("d", "M0 0 L10 10").to_node()]),
      ])
    },
  )
  let html = @UiHtml.render_to_html_sync(comp, ()).html()
  assert_true(
    html.contains(
      "<table><thead><tr><th>Name</th></tr></thead><tbody><tr><td>Moon</td></tr></tbody></table>",
    ),
  )
  assert_true(
    html.contains(
      "<svg viewBox=\"0 0 10 10\"><path d=\"M0 0 L10 10\"></path></svg>",
    ),
  )
}
