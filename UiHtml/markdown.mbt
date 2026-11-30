/// - **Overlay**: schema — Pure-MoonBit CommonMark subset to ViewNode renderer with safe URL allowlist.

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
fn find_sub(chars : Array[Char], start : Int32, needle : Array[Char]) -> Int32? {
  let n = chars.length()
  let m = needle.length()
  if m == 0 || start + m > n {
    return None
  }
  for i in start..<(n - m + 1) {
    let mut ok = true
    for j in 0..<m {
      if chars[i + j] != needle[j] {
        ok = false
        break
      }
    }
    if ok {
      return Some(i)
    }
  }
  None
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
fn[Msg, R] parse_inline(text : String) -> Array[@Ui.ViewNode[Msg, R]] {
  let chars = text.to_array()
  let n = chars.length()
  let out : Array[@Ui.ViewNode[Msg, R]] = []
  let plain = StringBuilder()
  let flush_plain = () => {
    let s = plain.to_string()
    if s != "" {
      out.push(@Ui.ViewNode::text(s))
      plain.reset()
    }
  }
  let mut i = 0
  while i < n {
    let ch = chars[i]
    // Inline code: `code`
    if ch == '`' {
      match find_sub(chars, i + 1, ['`']) {
        Some(close) => {
          flush_plain()
          out.push(
            @Ui.ViewBuilder::make("code").text_child(
              slice_chars(chars, i + 1, close),
            ),
          )
          i = close + 1
          continue
        }
        None => ()
      }
    }
    // Bold: **text**
    if ch == '*' && i + 1 < n && chars[i + 1] == '*' {
      match find_sub(chars, i + 2, ['*', '*']) {
        Some(close) => {
          flush_plain()
          out.push(
            @Ui.ViewBuilder::make("strong").children(
              parse_inline(slice_chars(chars, i + 2, close)),
            ),
          )
          i = close + 2
          continue
        }
        None => ()
      }
    }
    // Italic: *text*
    if ch == '*' {
      match find_sub(chars, i + 1, ['*']) {
        Some(close) if close > i + 1 => {
          flush_plain()
          out.push(
            @Ui.ViewBuilder::make("em").children(
              parse_inline(slice_chars(chars, i + 1, close)),
            ),
          )
          i = close + 1
          continue
        }
        _ => ()
      }
    }
    // Link: [label](url)
    if ch == '[' {
      match find_sub(chars, i + 1, [']', '(']) {
        Some(mid) =>
          match find_sub(chars, mid + 2, [')']) {
            Some(close) => {
              let label = slice_chars(chars, i + 1, mid)
              let url = slice_chars(chars, mid + 2, close).trim().to_owned()
              flush_plain()
              if markdown_is_allowed_url(url) {
                out.push(
                  @Ui.ViewBuilder::make("a")
                  .attr("href", url)
                  .children(parse_inline(label)),
                )
              } else {
                out.push(
                  @Ui.ViewBuilder::make("span").children(parse_inline(label)),
                )
              }
              i = close + 1
              continue
            }
            None => ()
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
fn heading_level(line : String) -> (Int32, String)? {
  let chars = line.to_array()
  let mut hashes = 0
  while hashes < chars.length() && hashes < 6 && chars[hashes] == '#' {
    hashes += 1
  }
  if hashes > 0 && hashes < chars.length() && chars[hashes] == ' ' {
    Some(
      (hashes, slice_chars(chars, hashes + 1, chars.length()).trim().to_owned()),
    )
  } else {
    None
  }
}

///|
fn is_ordered_item(line : String) -> String? {
  let chars = line.to_array()
  let mut i = 0
  while i < chars.length() && chars[i] >= '0' && chars[i] <= '9' {
    i += 1
  }
  if i > 0 && i + 1 < chars.length() && chars[i] == '.' && chars[i + 1] == ' ' {
    Some(slice_chars(chars, i + 2, chars.length()))
  } else {
    None
  }
}

///|
fn is_horizontal_rule(trimmed : String) -> Bool {
  if trimmed.length() < 3 {
    return false
  }
  let chars = trimmed.to_array()
  let first = chars[0]
  if first != '-' && first != '*' && first != '_' {
    return false
  }
  for c in chars {
    if c != first {
      return false
    }
  }
  true
}

///|
/// Render a CommonMark subset string to a safe, zero-XSS `@Ui.ViewNode[Msg, R]`.
/// Supports headings, fenced code blocks, ordered/unordered lists, blockquotes, horizontal rules,
/// paragraphs, and inline `` `code` ``, `**bold**`, `*italic*`, and `[label](safe-url)`.
pub fn[Msg, R] markdown_to_view(
  markdown : String,
  class_name? : String,
) -> @Ui.ViewNode[Msg, R] {
  let lines : Array[String] = []
  for raw in markdown.split("\n") {
    let s = raw.to_owned()
    if s.has_suffix("\r") {
      lines.push(s[:s.length() - 1].to_owned())
    } else {
      lines.push(s)
    }
  }
  let blocks : Array[@Ui.ViewNode[Msg, R]] = []
  let n = lines.length()
  let mut i = 0
  while i < n {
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
      let code_el = if lang != "" {
        @Ui.ViewBuilder::make("code")
        .class_name("language-" + lang)
        .text_child(code_lines.join("\n"))
      } else {
        @Ui.ViewBuilder::make("code").text_child(code_lines.join("\n"))
      }
      blocks.push(@Ui.ViewBuilder::make("pre").children([code_el]))
      continue
    }
    // Horizontal rule
    if is_horizontal_rule(trimmed) {
      blocks.push(@Ui.ViewBuilder::make("hr").to_node())
      i += 1
      continue
    }
    // ATX Heading
    match heading_level(trimmed) {
      Some((lvl, content)) => {
        blocks.push(
          @Ui.ViewBuilder::make("h" + lvl.to_string()).children(
            parse_inline(content),
          ),
        )
        i += 1
        continue
      }
      None => ()
    }
    // Blockquote
    if trimmed.has_prefix(">") {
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
      blocks.push(
        @Ui.ViewBuilder::make("blockquote").children([
          @Ui.ViewBuilder::make("p").children(
            parse_inline(quote_lines.join(" ")),
          ),
        ]),
      )
      continue
    }
    // Unordered list
    if trimmed.has_prefix("- ") || trimmed.has_prefix("* ") {
      let items : Array[@Ui.ViewNode[Msg, R]] = []
      while i < n {
        let lt = lines[i].trim().to_owned()
        if lt.has_prefix("- ") || lt.has_prefix("* ") {
          items.push(
            @Ui.ViewBuilder::make("li").children(
              parse_inline(lt[2:].to_owned()),
            ),
          )
          i += 1
        } else {
          break
        }
      }
      blocks.push(@Ui.ViewBuilder::make("ul").children(items))
      continue
    }
    // Ordered list
    match is_ordered_item(trimmed) {
      Some(_) => {
        let items : Array[@Ui.ViewNode[Msg, R]] = []
        while i < n {
          match is_ordered_item(lines[i].trim().to_owned()) {
            Some(content) => {
              items.push(
                @Ui.ViewBuilder::make("li").children(parse_inline(content)),
              )
              i += 1
            }
            None => break
          }
        }
        blocks.push(@Ui.ViewBuilder::make("ol").children(items))
        continue
      }
      None => ()
    }
    // Paragraph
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
      @Ui.ViewBuilder::make("p").children(parse_inline(para_lines.join(" "))),
    )
  }
  let root = match class_name {
    Some(cls) => @Ui.ViewBuilder::make("div").class_name(cls)
    None => @Ui.ViewBuilder::make("div")
  }
  root.children(blocks)
}
