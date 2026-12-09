/// - **Overlay**: raii-async — Pure-MoonBit streaming HTML5 SSR serializer, Head renderer, and safe JSON state/`"~query"` dehydration (`native + js`).

///|
/// Default DOM id of the inline `<script type="application/json">` hydration payload.
pub const HYDRATION_SCRIPT_ID : String = "__mbt_ui_state__"

///|
/// Append `raw` to `buf` with `&`, `<`, `>` (and `"` when `quote`) escaped.
/// Unescaped runs are copied as raw UTF-16 code-unit ranges (lone surrogates
/// included, exactly as the per-`Char` copy wrote them); the escaped characters
/// are ASCII, so cutting at them never splits a surrogate pair.
fn write_html_escaped(buf : StringBuilder, raw : String, quote : Bool) -> Unit {
  let n = raw.length()
  let mut start = 0
  for i in 0..<n {
    let rep = match raw.unsafe_get(i).to_int() {
      38 => "&amp;"
      60 => "&lt;"
      62 => "&gt;"
      34 if quote => "&quot;"
      _ => continue
    }
    if i > start {
      buf.write_substring(raw, start, i - start)
    }
    buf.write_string(rep)
    start = i + 1
  }
  if start == 0 {
    buf.write_string(raw)
  } else if start < n {
    buf.write_substring(raw, start, n - start)
  }
}

///|
/// First index of a character `write_html_escaped` rewrites, or `-1`.
fn html_escape_index(raw : String, quote : Bool) -> Int32 {
  for i in 0..<raw.length() {
    match raw.unsafe_get(i).to_int() {
      38 | 60 | 62 => return i
      34 if quote => return i
      _ => ()
    }
  }
  -1
}

///|
/// Escape text content for safe HTML5 interpolation.
pub fn escape_html_text(raw : String) -> String {
  if html_escape_index(raw, false) < 0 {
    return raw
  }
  let buf = StringBuilder()
  write_html_escaped(buf, raw, false)
  buf.to_string()
}

///|
/// Escape an HTML5 double-quoted attribute value.
pub fn escape_html_attr(raw : String) -> String {
  if html_escape_index(raw, true) < 0 {
    return raw
  }
  let buf = StringBuilder()
  write_html_escaped(buf, raw, true)
  buf.to_string()
}

///|
/// Escape serialized JSON for safe embedding inside `<script type="application/json">`.
pub fn escape_script_json(raw : String) -> String {
  let buf = StringBuilder()
  for ch in raw {
    match ch {
      '<' => buf.write_string("\\u003c")
      '>' => buf.write_string("\\u003e")
      '&' => buf.write_string("\\u0026")
      _ => buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
fn is_void_tag(tag : String) -> Bool {
  match tag {
    "area"
    | "base"
    | "br"
    | "col"
    | "embed"
    | "hr"
    | "img"
    | "input"
    | "link"
    | "meta"
    | "param"
    | "source"
    | "track"
    | "wbr" => true
    _ => false
  }
}

///|
fn write_rendered_node(node : @Ui.RenderedNode, buf : StringBuilder) -> Unit {
  match node {
    REmpty => ()
    RText(s) => write_html_escaped(buf, s, false)
    RDynText(compute) => write_html_escaped(buf, compute(), false)
    RFragment(items) =>
      for c in items {
        write_rendered_node(c, buf)
      }
    RElement(tag~, attrs~, dyn_attrs~, props~, children~, ..) => {
      buf.write_char('<')
      buf.write_string(tag)
      let mut has_value_attr = false
      for pair in attrs {
        if pair.0 == "value" {
          has_value_attr = true
        }
        buf.write_char(' ')
        buf.write_string(pair.0)
        if pair.1 != "" {
          buf.write_string("=\"")
          write_html_escaped(buf, pair.1, true)
          buf.write_char('"')
        }
      }
      for pair in dyn_attrs {
        let val = (pair.1)()
        if pair.0 == "value" {
          has_value_attr = true
        }
        buf.write_char(' ')
        buf.write_string(pair.0)
        if val != "" {
          buf.write_string("=\"")
          write_html_escaped(buf, val, true)
          buf.write_char('"')
        }
      }
      // Reflect controlled `value` / `checked` props into SSR markup so initial HTML matches client state.
      for pair in props {
        match pair {
          ("value", Str(v)) if !has_value_attr => {
            buf.write_string(" value=\"")
            write_html_escaped(buf, v, true)
            buf.write_char('"')
          }
          ("checked", Bool(true)) => buf.write_string(" checked")
          _ => ()
        }
      }
      buf.write_char('>')
      if !is_void_tag(tag) {
        for c in children {
          write_rendered_node(c, buf)
        }
        buf.write_string("</")
        buf.write_string(tag)
        buf.write_char('>')
      }
    }
  }
}

///|
/// Serialize a `@Ui.RenderedNode` tree into an escaped HTML5 string.
pub fn render_node_to_html(node : @Ui.RenderedNode) -> String {
  let buf = StringBuilder()
  write_rendered_node(node, buf)
  buf.to_string()
}

///|
/// Render `@Ui.HeadEntry` items to HTML `<title>` / `<meta>` / `<link>` tags.
pub fn render_head_entries(entries : ArrayView[@Ui.HeadEntry]) -> String {
  let buf = StringBuilder()
  for e in entries {
    match e {
      Title(t) => {
        buf.write_string("<title>")
        write_html_escaped(buf, t, false)
        buf.write_string("</title>")
      }
      Meta(name~, content~) => {
        buf.write_string("<meta name=\"")
        write_html_escaped(buf, name, true)
        buf.write_string("\" content=\"")
        write_html_escaped(buf, content, true)
        buf.write_string("\">")
      }
      Link(rel~, href~) => {
        buf.write_string("<link rel=\"")
        write_html_escaped(buf, rel, true)
        buf.write_string("\" href=\"")
        write_html_escaped(buf, href, true)
        buf.write_string("\">")
      }
    }
  }
  buf.to_string()
}

///|
/// A failed component instance recorded during server-side rendering (`Renderer.ServerFailure`).
#derive(Eq, Debug)
pub(all) struct SsrFailure {
  path : String
  phase : String
  message : String
}

///|
/// Output of `render_to_html` / `render_to_html_sync` containing HTML, `<head>`, settled `Model`,
/// failed component instances, and dehydrated JSON state (`models` + `"~query"`).
pub struct SsrResult[Model] {
  priv html_str : String
  priv head_str : String
  priv model_val : Model
  priv state_json : Json
  priv failure_list : Array[SsrFailure]
}

///|
/// Return the failed component instances recorded during SSR (`Rendered.failures`).
pub fn[Model] SsrResult::failures(self : SsrResult[Model]) -> Array[SsrFailure] {
  self.failure_list.copy()
}

///|
/// Return `true` when SSR recorded one or more component failures.
pub fn[Model] SsrResult::has_failures(self : SsrResult[Model]) -> Bool {
  !self.failure_list.is_empty()
}

///|
/// Return the rendered body HTML markup.
pub fn[Model] SsrResult::html(self : SsrResult[Model]) -> String {
  self.html_str
}

///|
/// Return the rendered `<head>` markup.
pub fn[Model] SsrResult::head_html(self : SsrResult[Model]) -> String {
  self.head_str
}

///|
/// Return the settled root `Model`.
pub fn[Model] SsrResult::model(self : SsrResult[Model]) -> Model {
  self.model_val
}

///|
/// Return the dehydrated JSON state string (including `models` and `"~query"`).
pub fn[Model] SsrResult::serialize_state(self : SsrResult[Model]) -> String {
  self.state_json.stringify()
}

///|
/// Return the `<script type="application/json" id="__mbt_ui_state__">` hydration tag.
pub fn[Model] SsrResult::hydration_script_tag(
  self : SsrResult[Model],
  script_id~ : String = HYDRATION_SCRIPT_ID,
) -> String {
  "<script type=\"application/json\" id=\"" +
  escape_html_attr(script_id) +
  "\">" +
  escape_script_json(self.serialize_state()) +
  "</script>"
}

///|
/// Render a full HTML5 document wrapping the app root container and hydration script.
pub fn[Model] SsrResult::document_html(
  self : SsrResult[Model],
  root_id~ : String = "app",
  client_script_src? : String,
) -> String {
  let script_tag = match client_script_src {
    Some(src) =>
      "<script type=\"module\" src=\"" + escape_html_attr(src) + "\"></script>"
    None => ""
  }
  "<!doctype html><html><head><meta charset=\"utf-8\">" +
  self.head_str +
  "</head><body><div id=\"" +
  escape_html_attr(root_id) +
  "\">" +
  self.html_str +
  "</div>" +
  self.hydration_script_tag() +
  script_tag +
  "</body></html>"
}

///|
/// Parse a serialized SSR hydration JSON string back into `Json`.
pub fn parse_hydration_state(raw : String) -> Json raise @json.ParseError {
  @json.parse(raw)
}

///|
/// Render a `UiComp[Props, Model, Msg, NoEnv]` on the server (`native` or `js`),
/// settling all active async `CompQuery`s and dehydrating `Model` + `"~query"` cache entries.
pub async fn[Props, Model, Msg] render_to_html(
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  head~ : ArrayView[@Ui.HeadEntry] = [],
  url~ : String = "/",
) -> SsrResult[Model] {
  let rt = @Ui.RuntimeContext::new(initial_url=url)
  let tree = @Ui.MountedTree::mount(comp, props, rt)
  tree.settle()
  let rendered = tree.render()
  // Allow one more settle in case a newly mounted child component issued a query.
  tree.settle()
  let final_rendered = tree.render()
  ignore(rendered)
  let res : SsrResult[Model] = {
    html_str: render_node_to_html(final_rendered),
    head_str: render_head_entries(head),
    model_val: tree.model(),
    state_json: tree.export_state_json(),
    failure_list: [],
  }
  tree.dispose()
  res
}

///|
/// Synchronously render a `UiComp` with synchronous queries/init (zero async overhead).
pub fn[Props, Model, Msg] render_to_html_sync(
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  head~ : ArrayView[@Ui.HeadEntry] = [],
  url~ : String = "/",
) -> SsrResult[Model] {
  let rt = @Ui.RuntimeContext::new(initial_url=url)
  let tree = @Ui.MountedTree::mount(comp, props, rt)
  let rendered = tree.render()
  let res : SsrResult[Model] = {
    html_str: render_node_to_html(rendered),
    head_str: render_head_entries(head),
    model_val: tree.model(),
    state_json: tree.export_state_json(),
    failure_list: [],
  }
  tree.dispose()
  res
}
