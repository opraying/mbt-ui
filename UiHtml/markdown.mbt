/// - **Overlay**: schema — Pure-MoonBit linear-time CommonMark + GFM task-list parser (`parse_markdown_lenient`) and zero-XSS ViewNode renderer (`#11284`, `#11428`, `#11430`).

///|
/// Maximum shared nesting depth for Markdown blocks and inline constructs (`#11428`).
pub const MARKDOWN_MAX_NESTING : Int32 = 100

///|
/// Maximum nested parentheses allowed inside a Markdown link destination (`#11430`).
pub const MARKDOWN_MAX_LINK_PARENS : Int32 = 32

///|
/// Diagnostic produced by `parse_markdown_lenient` when unsupported or disallowed syntax is recovered as text (`#11284`).
#derive(Eq, Debug)
pub(all) struct MarkdownProblem {
  line : Int32
  message : String
}

///|
/// Inline AST node produced by `parse_markdown_lenient`.
#derive(Eq, Debug)
pub(all) enum MarkdownInline {
  Text(String)
  Code(String)
  Strong(Array[MarkdownInline])
  Emphasis(Array[MarkdownInline])
  Link(url~ : String, children~ : Array[MarkdownInline])
  DisallowedLink(Array[MarkdownInline])
}

///|
/// One item of a Markdown list (`checked` is `Some(false)` for `- [ ]`, `Some(true)` for `- [x]`/`- [X]`,
/// and `None` for ordinary list items, `#11284`).
#derive(Eq, Debug)
pub(all) struct MarkdownListItem {
  checked : Bool?
  blocks : Array[MarkdownBlock]
}

///|
/// Block AST node produced by `parse_markdown_lenient`.
#derive(Eq, Debug)
pub(all) enum MarkdownBlock {
  Heading(level~ : Int32, content~ : Array[MarkdownInline])
  Paragraph(Array[MarkdownInline])
  CodeBlock(lang~ : String, code~ : String)
  Blockquote(Array[MarkdownBlock])
  List(ordered~ : Bool, items~ : Array[MarkdownListItem])
  ThematicBreak
}

///|
/// Parsed Markdown document AST (`#11284`).
#derive(Eq, Debug)
pub(all) struct MarkdownDocument {
  blocks : Array[MarkdownBlock]
}

///|
/// Result of `parse_markdown_lenient`: recovered `document` plus any line-numbered `problems` (`#11284`).
#derive(Eq, Debug)
pub(all) struct LenientParsed {
  document : MarkdownDocument
  problems : Array[MarkdownProblem]
}

///|
/// Return `true` when `raw_url` is safe for an `<a href="...">` link.
/// Allows relative paths (`#`, `/`, `./`, `../`), `http://`, `https://`, and `mailto:`;
/// blocks `javascript:`, `vbscript:`, `data:`, `file:`, and unknown schemes.
pub fn markdown_is_allowed_url(raw_url : String) -> Bool {
  let buf = StringBuilder()
  for ch in raw_url {
    let code = ch.to_int()
    if code > 0x20 && code != 0x7f {
      buf.write_char(ch)
    }
  }
  let cleaned = buf.to_string()
  if cleaned == "" {
    return false
  }
  if cleaned.has_prefix("#") ||
    cleaned.has_prefix("./") ||
    cleaned.has_prefix("../") {
    return true
  }
  if cleaned.has_prefix("/") && !cleaned.has_prefix("//") {
    return true
  }
  let lower = cleaned.to_lower()
  if lower.has_prefix("http://") ||
    lower.has_prefix("https://") ||
    lower.has_prefix("mailto:") {
    return true
  }
  // Reject any explicit scheme (`foo:`) or protocol-relative `//`.
  if cleaned.contains(":") || cleaned.has_prefix("//") {
    return false
  }
  true
}

///|
fn slice_chars(chars : Array[Char], start : Int32, end_excl : Int32) -> String {
  let buf = StringBuilder()
  for i in start..<end_excl {
    buf.write_char(chars[i])
  }
  buf.to_string()
}

///|
/// Scan forward for a single character `target` within `[start, end_excl)`.
fn find_char_in(
  chars : Array[Char],
  start : Int32,
  end_excl : Int32,
  target : Char,
) -> Int32? {
  for i in start..<end_excl {
    if chars[i] == target {
      return Some(i)
    }
  }
  None
}

///|
/// Scan forward for `**` within `[start, end_excl)`.
fn find_dstar_in(
  chars : Array[Char],
  start : Int32,
  end_excl : Int32,
) -> Int32? {
  if start + 1 >= end_excl {
    return None
  }
  for i in start..<(end_excl - 1) {
    if chars[i] == '*' && chars[i + 1] == '*' {
      return Some(i)
    }
  }
  None
}

///|
/// Scan forward from `[` at `open_idx` for a matching `](` without crossing another unescaped `[`.
/// Stopping at an inner `[` keeps `"[".repeat(n) + "[a](u)"` strictly O(n) linear (`#11430`).
fn find_link_mid_linear(
  chars : Array[Char],
  open_idx : Int32,
  end_excl : Int32,
) -> Int32? {
  let mut i = open_idx + 1
  while i + 1 < end_excl {
    let c = chars[i]
    if c == '[' {
      return None
    }
    if c == ']' {
      if chars[i + 1] == '(' {
        return Some(i)
      }
      return None
    }
    i += 1
  }
  None
}

///|
/// Scan a link destination starting at `dest_start` (just after `](`), balancing parentheses up to
/// `MARKDOWN_MAX_LINK_PARENS` (32) levels (`#11430`). Returns `Some(close_paren_idx)` or `None`.
fn find_link_close_linear(
  chars : Array[Char],
  dest_start : Int32,
  end_excl : Int32,
) -> Int32? {
  let mut depth = 0
  let mut i = dest_start
  while i < end_excl {
    let c = chars[i]
    if c == '(' {
      depth += 1
      if depth > MARKDOWN_MAX_LINK_PARENS {
        return None
      }
    } else if c == ')' {
      if depth == 0 {
        return Some(i)
      }
      depth -= 1
    } else if c == '\n' {
      return None
    }
    i += 1
  }
  None
}

///|
priv struct InlineLimits {
  mut no_backtick : Bool
  mut no_dstar : Bool
  mut no_star : Bool
  mut no_rparen : Bool
  mut reported_nesting : Bool
}

///|
fn parse_inline_range(
  chars : Array[Char],
  start : Int32,
  end_excl : Int32,
  depth : Int32,
  line : Int32,
  limits : InlineLimits,
  problems : Array[MarkdownProblem],
) -> Array[MarkdownInline] {
  let out : Array[MarkdownInline] = []
  let plain = StringBuilder()
  let flush_plain = () => {
    let s = plain.to_string()
    if s != "" {
      out.push(Text(s))
      plain.reset()
    }
  }
  let mut i = start
  while i < end_excl {
    let ch = chars[i]
    // Inline code: `code`
    if ch == '`' && !limits.no_backtick {
      match find_char_in(chars, i + 1, end_excl, '`') {
        Some(close) => {
          flush_plain()
          out.push(Code(slice_chars(chars, i + 1, close)))
          i = close + 1
          continue
        }
        None => limits.no_backtick = true
      }
    }
    // Bold: **text**
    if ch == '*' && i + 1 < end_excl && chars[i + 1] == '*' && !limits.no_dstar {
      match find_dstar_in(chars, i + 2, end_excl) {
        Some(close) => {
          if depth >= MARKDOWN_MAX_NESTING {
            if !limits.reported_nesting {
              limits.reported_nesting = true
              problems.push({
                line,
                message: "nesting exceeds maximum depth of \{MARKDOWN_MAX_NESTING}",
              })
            }
            plain.write_string("**")
            i += 2
            continue
          }
          flush_plain()
          out.push(
            Strong(
              parse_inline_range(
                chars,
                i + 2,
                close,
                depth + 1,
                line,
                limits,
                problems,
              ),
            ),
          )
          i = close + 2
          continue
        }
        None => limits.no_dstar = true
      }
    }
    // Italic: *text*
    if ch == '*' && !limits.no_star {
      match find_char_in(chars, i + 1, end_excl, '*') {
        Some(close) if close > i + 1 => {
          if depth >= MARKDOWN_MAX_NESTING {
            if !limits.reported_nesting {
              limits.reported_nesting = true
              problems.push({
                line,
                message: "nesting exceeds maximum depth of \{MARKDOWN_MAX_NESTING}",
              })
            }
            plain.write_char(ch)
            i += 1
            continue
          }
          flush_plain()
          out.push(
            Emphasis(
              parse_inline_range(
                chars,
                i + 1,
                close,
                depth + 1,
                line,
                limits,
                problems,
              ),
            ),
          )
          i = close + 1
          continue
        }
        None => limits.no_star = true
        _ => ()
      }
    }
    // Link: [label](url)
    if ch == '[' && !limits.no_rparen {
      match find_link_mid_linear(chars, i, end_excl) {
        Some(mid) =>
          match find_link_close_linear(chars, mid + 2, end_excl) {
            Some(close) => {
              if depth >= MARKDOWN_MAX_NESTING {
                if !limits.reported_nesting {
                  limits.reported_nesting = true
                  problems.push({
                    line,
                    message: "nesting exceeds maximum depth of \{MARKDOWN_MAX_NESTING}",
                  })
                }
                plain.write_char(ch)
                i += 1
                continue
              }
              let url = slice_chars(chars, mid + 2, close).trim().to_owned()
              flush_plain()
              let label_nodes = parse_inline_range(
                chars,
                i + 1,
                mid,
                depth + 1,
                line,
                limits,
                problems,
              )
              if markdown_is_allowed_url(url) {
                out.push(Link(url~, children=label_nodes))
              } else {
                problems.push({ line, message: "disallowed link URL: " + url, })
                out.push(DisallowedLink(label_nodes))
              }
              i = close + 1
              continue
            }
            None =>
              // Only set global no_rparen if there is truly no ')' left in the remaining text.
              if find_char_in(chars, mid + 2, end_excl, ')') is None {
                limits.no_rparen = true
              }
          }
        None => ()
      }
    }
    plain.write_char(ch)
    i += 1
  }
  flush_plain()
  out
}

///|
fn parse_inline_ast(
  text : String,
  depth : Int32,
  line : Int32,
  problems : Array[MarkdownProblem],
) -> Array[MarkdownInline] {
  let chars = text.to_array()
  let limits : InlineLimits = {
    no_backtick: false,
    no_dstar: false,
    no_star: false,
    no_rparen: false,
    reported_nesting: false,
  }
  parse_inline_range(chars, 0, chars.length(), depth, line, limits, problems)
}

///|
/// The block-prefix scanners below only inspect ASCII markers (`#`, digits,
/// `.`, ` `, `-`, `*`, `_`), so UTF-16 code-unit offsets equal character
/// offsets up to the marker and the remainder is an exact substring.
fn heading_level(line : String) -> (Int32, String)? {
  let len = line.length()
  let mut hashes = 0
  while hashes < len && hashes < 6 && line.unsafe_get(hashes) == '#' {
    hashes += 1
  }
  if hashes > 0 && hashes < len && line.unsafe_get(hashes) == ' ' {
    Some(
      (
        hashes,
        line.unsafe_substring(start=hashes + 1, end=len).trim().to_owned(),
      ),
    )
  } else {
    None
  }
}

///|
fn is_ordered_item(line : String) -> String? {
  let len = line.length()
  let mut i = 0
  while i < len && line.unsafe_get(i) >= '0' && line.unsafe_get(i) <= '9' {
    i += 1
  }
  if i > 0 &&
    i + 1 < len &&
    line.unsafe_get(i) == '.' &&
    line.unsafe_get(i + 1) == ' ' {
    Some(line.unsafe_substring(start=i + 2, end=len))
  } else {
    None
  }
}

///|
fn is_horizontal_rule(trimmed : String) -> Bool {
  if trimmed.length() < 3 {
    return false
  }
  let first = trimmed.unsafe_get(0)
  if first != '-' && first != '*' && first != '_' {
    return false
  }
  for i in 1..<trimmed.length() {
    if trimmed.unsafe_get(i) != first {
      return false
    }
  }
  true
}

///|
/// Parse an optional GFM task-list checkbox prefix (`[ ] `, `[x] `, `[X] `) from a list item's text (`#11284`).
fn parse_task_prefix(content : String) -> (Bool?, String) {
  if content.has_prefix("[ ] ") {
    (Some(false), content[4:].to_owned())
  } else if content.has_prefix("[x] ") || content.has_prefix("[X] ") {
    (Some(true), content[4:].to_owned())
  } else if content == "[ ]" {
    (Some(false), "")
  } else if content == "[x]" || content == "[X]" {
    (Some(true), "")
  } else {
    (None, content)
  }
}

///|
fn parse_blocks(
  lines : Array[String],
  line_offset : Int32,
  depth : Int32,
  problems : Array[MarkdownProblem],
) -> Array[MarkdownBlock] {
  let blocks : Array[MarkdownBlock] = []
  let n = lines.length()
  let mut i = 0
  while i < n {
    let line_num = line_offset + i + 1
    let line = lines[i]
    let trimmed = line.trim().to_owned()
    if trimmed == "" {
      i += 1
      continue
    }
    // Fenced code block ```lang
    if trimmed.has_prefix("```") {
      let lang = trimmed[3:].trim().to_owned()
      i += 1
      let code_lines : Array[String] = []
      while i < n && !lines[i].trim().to_owned().has_prefix("```") {
        code_lines.push(lines[i])
        i += 1
      }
      if i < n {
        i += 1
      }
      blocks.push(CodeBlock(lang~, code=code_lines.join("\n")))
      continue
    }
    // Horizontal rule
    if is_horizontal_rule(trimmed) {
      blocks.push(ThematicBreak)
      i += 1
      continue
    }
    // ATX Heading
    match heading_level(trimmed) {
      Some((lvl, content)) => {
        blocks.push(
          Heading(
            level=lvl,
            content=parse_inline_ast(content, depth, line_num, problems),
          ),
        )
        i += 1
        continue
      }
      None => ()
    }
    // Blockquote (bounded by MARKDOWN_MAX_NESTING to prevent stack overflow, #11428)
    if trimmed.has_prefix(">") {
      if depth >= MARKDOWN_MAX_NESTING {
        problems.push({
          line: line_num,
          message: "nesting exceeds maximum depth of \{MARKDOWN_MAX_NESTING}",
        })
        blocks.push(
          Paragraph(parse_inline_ast(trimmed, depth, line_num, problems)),
        )
        i += 1
        continue
      }
      let start_line_offset = line_offset + i
      let quote_lines : Array[String] = []
      while i < n {
        let qt = lines[i].trim().to_owned()
        if qt.has_prefix("> ") {
          quote_lines.push(qt[2:].to_owned())
          i += 1
        } else if qt.has_prefix(">") {
          quote_lines.push(qt[1:].to_owned())
          i += 1
        } else {
          break
        }
      }
      let inner = parse_blocks(
        quote_lines,
        start_line_offset,
        depth + 1,
        problems,
      )
      blocks.push(Blockquote(inner))
      continue
    }
    // Unordered list (with GFM task list items `- [ ]` / `- [x]`, #11284)
    if trimmed.has_prefix("- ") || trimmed.has_prefix("* ") {
      let items : Array[MarkdownListItem] = []
      while i < n {
        let item_line = line_offset + i + 1
        let lt = lines[i].trim().to_owned()
        if lt.has_prefix("- ") || lt.has_prefix("* ") {
          let (checked, body) = parse_task_prefix(lt[2:].to_owned())
          items.push({
            checked,
            blocks: [
              Paragraph(parse_inline_ast(body, depth + 1, item_line, problems)),
            ],
          })
          i += 1
        } else {
          break
        }
      }
      blocks.push(List(ordered=false, items~))
      continue
    }
    // Ordered list
    match is_ordered_item(trimmed) {
      Some(_) => {
        let items : Array[MarkdownListItem] = []
        while i < n {
          let item_line = line_offset + i + 1
          match is_ordered_item(lines[i].trim().to_owned()) {
            Some(content) => {
              let (checked, body) = parse_task_prefix(content)
              items.push({
                checked,
                blocks: [
                  Paragraph(
                    parse_inline_ast(body, depth + 1, item_line, problems),
                  ),
                ],
              })
              i += 1
            }
            None => break
          }
        }
        blocks.push(List(ordered=true, items~))
        continue
      }
      None => ()
    }
    // Paragraph
    let para_line = line_num
    let para_lines : Array[String] = []
    while i < n {
      let pt = lines[i].trim().to_owned()
      if pt == "" ||
        pt.has_prefix("```") ||
        pt.has_prefix(">") ||
        pt.has_prefix("- ") ||
        pt.has_prefix("* ") ||
        is_horizontal_rule(pt) ||
        heading_level(pt) is Some(_) ||
        is_ordered_item(pt) is Some(_) {
        break
      }
      para_lines.push(pt)
      i += 1
    }
    blocks.push(
      Paragraph(
        parse_inline_ast(para_lines.join(" "), depth, para_line, problems),
      ),
    )
  }
  blocks
}

///|
/// Parse Markdown leniently into a `MarkdownDocument` AST plus line-numbered `MarkdownProblem` diagnostics (`#11284`).
/// Runs in linear O(n) time (`#11430`), enforces the 100-level shared nesting limit without stack overflow (`#11428`),
/// and supports GFM task list items (`- [ ]` / `- [x]`).
pub fn parse_markdown_lenient(markdown : String) -> LenientParsed {
  let clean = if markdown.has_prefix("\u{FEFF}") {
    markdown[1:].to_owned()
  } else {
    markdown
  }
  let lines : Array[String] = []
  for raw in clean.split("\n") {
    let s = raw.to_owned()
    if s.has_suffix("\r") {
      lines.push(s[:s.length() - 1].to_owned())
    } else {
      lines.push(s)
    }
  }
  let problems : Array[MarkdownProblem] = []
  let blocks = parse_blocks(lines, 0, 0, problems)
  { document: { blocks, }, problems, }
}

///|
fn[Msg, R] render_inline(node : MarkdownInline) -> @Ui.ViewNode[Msg, R] {
  match node {
    Text(s) => @Ui.ViewNode::text(s)
    Code(s) => @Ui.ViewBuilder::make("code").text_child(s)
    Strong(xs) =>
      @Ui.ViewBuilder::make("strong").children(xs.map(render_inline))
    Emphasis(xs) => @Ui.ViewBuilder::make("em").children(xs.map(render_inline))
    Link(url~, children~) =>
      @Ui.ViewBuilder::make("a")
      .attr("href", url)
      .children(children.map(render_inline))
    DisallowedLink(children) =>
      @Ui.ViewBuilder::make("span").children(children.map(render_inline))
  }
}

///|
fn[Msg, R] render_list_item(item : MarkdownListItem) -> @Ui.ViewNode[Msg, R] {
  let children : Array[@Ui.ViewNode[Msg, R]] = []
  match item.checked {
    Some(is_checked) => {
      let cb = @Ui.ViewBuilder::make("input")
        .attr("type", "checkbox")
        .bool_attr("disabled", true)
        .bool_attr("checked", is_checked)
        .prop_bool("checked", is_checked)
        .to_node()
      children.push(cb)
    }
    None => ()
  }
  if item.blocks.length() == 1 {
    match item.blocks[0] {
      Paragraph(inlines) =>
        for inl in inlines {
          children.push(render_inline(inl))
        }
      other => children.push(render_block(other))
    }
  } else {
    for blk in item.blocks {
      children.push(render_block(blk))
    }
  }
  @Ui.ViewBuilder::make("li").children(children)
}

///|
fn[Msg, R] render_block(block : MarkdownBlock) -> @Ui.ViewNode[Msg, R] {
  match block {
    Heading(level~, content~) =>
      @Ui.ViewBuilder::make("h" + level.to_string()).children(
        content.map(render_inline),
      )
    Paragraph(content) =>
      @Ui.ViewBuilder::make("p").children(content.map(render_inline))
    CodeBlock(lang~, code~) => {
      let code_el = if lang != "" {
        @Ui.ViewBuilder::make("code")
        .class_name("language-" + lang)
        .text_child(code)
      } else {
        @Ui.ViewBuilder::make("code").text_child(code)
      }
      @Ui.ViewBuilder::make("pre").children([code_el])
    }
    Blockquote(inner) =>
      @Ui.ViewBuilder::make("blockquote").children(inner.map(render_block))
    List(ordered~, items~) =>
      @Ui.ViewBuilder::make(if ordered { "ol" } else { "ul" }).children(
        items.map(render_list_item),
      )
    ThematicBreak => @Ui.ViewBuilder::make("hr").to_node()
  }
}

///|
/// Render a parsed `MarkdownDocument` to a safe, zero-XSS `@Ui.ViewNode[Msg, R]` (`#11284`).
pub fn[Msg, R] markdown_document_to_view(
  doc : MarkdownDocument,
  class_name? : String,
) -> @Ui.ViewNode[Msg, R] {
  let root = match class_name {
    Some(cls) => @Ui.ViewBuilder::make("div").class_name(cls)
    None => @Ui.ViewBuilder::make("div")
  }
  root.children(doc.blocks.map(render_block))
}

///|
/// Parsed Markdown document with extracted leading YAML frontmatter (`--- ... ---`).
pub struct MarkdownWithFrontmatter {
  frontmatter : Map[String, String]
  raw_frontmatter : String
  body : String
  parsed : LenientParsed
}

///|
/// Extract an optional leading YAML frontmatter block (`--- ... ---`) and parse the Markdown body (`#11635`).
pub fn parse_markdown_frontmatter(markdown : String) -> MarkdownWithFrontmatter {
  let clean = if markdown.has_prefix("\u{FEFF}") {
    markdown[1:].to_owned()
  } else {
    markdown
  }
  let lines : Array[String] = []
  for raw in clean.split("\n") {
    let s = raw.to_owned()
    if s.has_suffix("\r") {
      lines.push(s[:s.length() - 1].to_owned())
    } else {
      lines.push(s)
    }
  }
  let fm : Map[String, String] = Map([])
  if lines.length() >= 2 && lines[0].trim().to_owned() == "---" {
    let mut end_idx = -1
    for i in 1..<lines.length() {
      let trimmed = lines[i].trim().to_owned()
      if trimmed == "---" || trimmed == "..." {
        end_idx = i
        break
      }
    }
    if end_idx > 0 {
      let fm_lines : Array[String] = []
      for i in 1..<end_idx {
        let line = lines[i]
        fm_lines.push(line)
        match line.find(":") {
          Some(at) if at > 0 => {
            let k = line[:at].trim().to_owned()
            let mut v = line[at + 1:].trim().to_owned()
            if (v.has_prefix("\"") && v.has_suffix("\"") && v.length() >= 2) ||
              (v.has_prefix("'") && v.has_suffix("'") && v.length() >= 2) {
              v = v[1:v.length() - 1].to_owned()
            }
            if k != "" {
              fm[k] = v
            }
          }
          _ => ()
        }
      }
      let mut start_body = end_idx + 1
      while start_body < lines.length() &&
            lines[start_body].trim().to_owned() == "" {
        start_body += 1
      }
      let body_lines : Array[String] = []
      for i in start_body..<lines.length() {
        body_lines.push(lines[i])
      }
      let body = body_lines.join("\n")
      return {
        frontmatter: fm,
        raw_frontmatter: fm_lines.join("\n"),
        body,
        parsed: parse_markdown_lenient(body),
      }
    }
  }
  {
    frontmatter: fm,
    raw_frontmatter: "",
    body: clean,
    parsed: parse_markdown_lenient(clean),
  }
}

///|
/// Render a CommonMark + GFM task-list string to a safe, zero-XSS `@Ui.ViewNode[Msg, R]`.
/// Supports headings, fenced code blocks, ordered/unordered/task lists, nested blockquotes,
/// horizontal rules, paragraphs, and inline `` `code` ``, `**bold**`, `*italic*`, and `[label](safe-url)`.
pub fn[Msg, R] markdown_to_view(
  markdown : String,
  class_name? : String,
) -> @Ui.ViewNode[Msg, R] {
  let parsed = parse_markdown_lenient(markdown)
  markdown_document_to_view(parsed.document, class_name?)
}
