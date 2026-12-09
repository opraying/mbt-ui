/// - **Overlay**: builder-values — Pure-MoonBit route pattern matching (`UiRoute`, `TypedRoutes`), form validation (`FormValidator`, `FormState`, `FieldView`), and document `Head` metadata.

///|
priv enum RouteSeg {
  Lit(String)
  Param(String)
  Wildcard
}

///|
/// A typed route pattern created with `UiRoute::make` (e.g. `"/tasks/:id"` or catch-all `"/*"`).
pub struct UiRoute {
  priv pattern : String
  priv segs : Array[RouteSeg]
}

///|
fn hex_nibble(ch : Char) -> Int32? {
  if ch >= '0' && ch <= '9' {
    Some(ch.to_int() - '0'.to_int())
  } else if ch >= 'a' && ch <= 'f' {
    Some(ch.to_int() - 'a'.to_int() + 10)
  } else if ch >= 'A' && ch <= 'F' {
    Some(ch.to_int() - 'A'.to_int() + 10)
  } else {
    None
  }
}

///|
/// Linear-time percent decoder (`%XX` UTF-8 sequences). Returns `None` on malformed escapes (`#11215`).
fn decode_uri_component_linear(raw : String) -> String? {
  if !raw.contains("%") {
    return Some(raw)
  }
  let chars = raw.to_array()
  let n = chars.length()
  let bytes : Array[Byte] = Array(capacity=n)
  let mut i = 0
  while i < n {
    let ch = chars[i]
    if ch == '%' {
      if i + 2 >= n {
        return None
      }
      match (hex_nibble(chars[i + 1]), hex_nibble(chars[i + 2])) {
        (Some(hi), Some(lo)) => {
          bytes.push(((hi << 4) | lo).to_byte())
          i += 3
        }
        _ => return None
      }
    } else {
      let code = ch.to_int()
      if code < 0x80 {
        bytes.push(code.to_byte())
      } else if code < 0x800 {
        bytes.push((0xC0 | (code >> 6)).to_byte())
        bytes.push((0x80 | (code & 0x3F)).to_byte())
      } else if code < 0x10000 {
        bytes.push((0xE0 | (code >> 12)).to_byte())
        bytes.push((0x80 | ((code >> 6) & 0x3F)).to_byte())
        bytes.push((0x80 | (code & 0x3F)).to_byte())
      } else {
        bytes.push((0xF0 | (code >> 18)).to_byte())
        bytes.push((0x80 | ((code >> 12) & 0x3F)).to_byte())
        bytes.push((0x80 | ((code >> 6) & 0x3F)).to_byte())
        bytes.push((0x80 | (code & 0x3F)).to_byte())
      }
      i += 1
    }
  }
  // Validate and decode UTF-8 bytes linearly.
  let out = StringBuilder()
  let m = bytes.length()
  let mut k = 0
  while k < m {
    let b0 = bytes[k].to_int()
    if b0 < 0x80 {
      out.write_char(Int32::unsafe_to_char(b0))
      k += 1
    } else if (b0 & 0xE0) == 0xC0 {
      if k + 1 >= m {
        return None
      }
      let b1 = bytes[k + 1].to_int()
      if (b1 & 0xC0) != 0x80 {
        return None
      }
      let cp = ((b0 & 0x1F) << 6) | (b1 & 0x3F)
      if cp < 0x80 {
        return None
      }
      out.write_char(Int32::unsafe_to_char(cp))
      k += 2
    } else if (b0 & 0xF0) == 0xE0 {
      if k + 2 >= m {
        return None
      }
      let b1 = bytes[k + 1].to_int()
      let b2 = bytes[k + 2].to_int()
      if (b1 & 0xC0) != 0x80 || (b2 & 0xC0) != 0x80 {
        return None
      }
      let cp = ((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F)
      if cp < 0x800 || (cp >= 0xD800 && cp <= 0xDFFF) {
        return None
      }
      out.write_char(Int32::unsafe_to_char(cp))
      k += 3
    } else if (b0 & 0xF8) == 0xF0 {
      if k + 3 >= m {
        return None
      }
      let b1 = bytes[k + 1].to_int()
      let b2 = bytes[k + 2].to_int()
      let b3 = bytes[k + 3].to_int()
      if (b1 & 0xC0) != 0x80 || (b2 & 0xC0) != 0x80 || (b3 & 0xC0) != 0x80 {
        return None
      }
      let cp = ((b0 & 0x07) << 18) |
        ((b1 & 0x3F) << 12) |
        ((b2 & 0x3F) << 6) |
        (b3 & 0x3F)
      if cp < 0x10000 || cp > 0x10FFFF {
        return None
      }
      out.write_char(Int32::unsafe_to_char(cp))
      k += 4
    } else {
      return None
    }
  }
  Some(out.to_string())
}

///|
/// Linear-time O(n) path preprocessing: strips query/hash, trims trailing slashes with an index loop (`#11422`),
/// and splits non-empty path segments.
fn split_path_segments(path : String) -> Array[String] {
  let mut clean_end = path.length()
  match path.find("?") {
    Some(i) if i < clean_end => clean_end = i
    _ => ()
  }
  match path.find("#") {
    Some(i) if i < clean_end => clean_end = i
    _ => ()
  }
  // Linear trailing slash trim (avoids quadratic regex backtracking on long slash runs, #11422).
  let chars = path[:clean_end].to_owned().to_array()
  let mut trimmed_end = chars.length()
  while trimmed_end > 1 && chars[trimmed_end - 1] == '/' {
    trimmed_end -= 1
  }
  let out : Array[String] = []
  let mut seg_start = 0
  for i in 0..<=trimmed_end {
    let at_end = i == trimmed_end
    if at_end || chars[i] == '/' {
      if i > seg_start {
        let buf = StringBuilder()
        for j in seg_start..<i {
          buf.write_char(chars[j])
        }
        out.push(buf.to_string())
      }
      seg_start = i + 1
    }
  }
  out
}

///|
/// Parse URL search query pairs (`a=1&b=2&a=3`) in O(n) linear time without quadratic array copies (`#11422`).
/// Returns `None` if any key or value contains a malformed percent-escape.
pub fn parse_search_params(search : String) -> Map[String, Array[String]]? {
  let out : Map[String, Array[String]] = Map([])
  let body = if search.has_prefix("?") { search[1:].to_owned() } else { search }
  if body == "" {
    return Some(out)
  }
  for raw_pair in body.split("&") {
    let pair = raw_pair.to_owned()
    if pair == "" {
      continue
    }
    let (raw_k, raw_v) = match pair.find("=") {
      Some(at) => (pair[:at].to_owned(), pair[at + 1:].to_owned())
      None => (pair, "")
    }
    let k_plus = raw_k.replace_all(old="+", new=" ")
    let v_plus = raw_v.replace_all(old="+", new=" ")
    let key = match decode_uri_component_linear(k_plus) {
      Some(s) => s
      None => return None
    }
    let val = match decode_uri_component_linear(v_plus) {
      Some(s) => s
      None => return None
    }
    match out.get(key) {
      Some(arr) => arr.push(val)
      None => out[key] = [val]
    }
  }
  Some(out)
}

///|
/// Create a route pattern (`UiRoute::make("/items/:id", param_names=["id"])`, or catch-all `"/*"`).
pub fn UiRoute::make(
  path : String,
  param_names~ : ArrayView[String] = [],
) -> UiRoute {
  ignore(param_names)
  let raw_segs = split_path_segments(path)
  let segs : Array[RouteSeg] = Array(capacity=raw_segs.length())
  for s in raw_segs {
    if s == "*" {
      segs.push(Wildcard)
    } else if s.has_prefix(":") && s.length() > 1 {
      segs.push(Param(s[1:].to_owned()))
    } else {
      segs.push(Lit(s))
    }
  }
  { pattern: path, segs, }
}

///|
/// Return the original pattern string of this `UiRoute`.
pub fn UiRoute::pattern(self : UiRoute) -> String {
  self.pattern
}

///|
/// A parsed matched route entry containing `tag`, `params`, `search`, and `hash`.
#derive(Eq, Debug)
pub struct MatchedRoute {
  priv tag_name : String
  priv params_map : Map[String, String]
  priv search_str : String
  priv hash_str : String
}

///|
/// Construct a `MatchedRoute` value from variant `tag` and key-value `params`.
pub fn MatchedRoute::make(
  tag : String,
  params~ : ArrayView[(String, String)] = [],
  search~ : String = "",
  hash~ : String = "",
) -> MatchedRoute {
  let params_map : Map[String, String] = Map([])
  for pair in params {
    params_map[pair.0] = pair.1
  }
  { tag_name: tag, params_map, search_str: search, hash_str: hash, }
}

///|
/// Return the matched route tag name.
pub fn MatchedRoute::tag(self : MatchedRoute) -> String {
  self.tag_name
}

///|
/// Look up a captured path parameter by name.
pub fn MatchedRoute::param(self : MatchedRoute, name : String) -> String? {
  self.params_map.get(name)
}

///|
/// Return the raw query string (without leading `?`, or empty).
pub fn MatchedRoute::search(self : MatchedRoute) -> String {
  self.search_str
}

///|
/// Return the raw hash fragment (without leading `#`, or empty).
pub fn MatchedRoute::hash(self : MatchedRoute) -> String {
  self.hash_str
}

///|
/// A bidirectional ADT router mapping URLs to/from MoonBit route enum `R`.
pub struct TypedRoutes[R] {
  priv entries : Array[(String, UiRoute)]
  priv decode : (MatchedRoute) -> R?
  priv encode : (R) -> MatchedRoute
}

///|
/// Construct a `TypedRoutes[R]` from named `(tag, UiRoute)` entries and `decode`/`encode` codecs.
pub fn[R] TypedRoutes::make(
  routes : ArrayView[(String, UiRoute)],
  decode~ : (MatchedRoute) -> R?,
  encode~ : (R) -> MatchedRoute,
) -> TypedRoutes[R] {
  let entries : Array[(String, UiRoute)] = Array(capacity=routes.length())
  for pair in routes {
    entries.push(pair)
  }
  { entries, decode, encode, }
}

///|
fn extract_search_and_hash(url : String) -> (String, String) {
  let (before_hash, hash_str) = match url.find("#") {
    Some(i) => (url[:i].to_owned(), url[i + 1:].to_owned())
    None => (url, "")
  }
  let search_str = match before_hash.find("?") {
    Some(i) => before_hash[i + 1:].to_owned()
    None => ""
  }
  (search_str, hash_str)
}

///|
/// Parse a URL path/query/hash string into `R?`.
/// Decodes percent-escaped path segments; malformed percent-escapes or malformed search escapes
/// route directly to a declared `"/*"` catch-all route (preserving raw segments in `params["*"]`),
/// or return `None` when no catch-all route is declared (`#11215`, `#11422`).
pub fn[R] TypedRoutes::parse(self : TypedRoutes[R], url : String) -> R? {
  let raw_segs = split_path_segments(url)
  let (search_str, hash_str) = extract_search_and_hash(url)
  let decoded_segs : Array[String] = Array(capacity=raw_segs.length())
  let mut malformed = false
  for part in raw_segs {
    match decode_uri_component_linear(part) {
      Some(d) => decoded_segs.push(d)
      None => {
        malformed = true
        decoded_segs.push(part)
      }
    }
  }
  if search_str != "" && parse_search_params(search_str) is None {
    malformed = true
  }
  let mut catch_all_entry : (String, UiRoute)? = None
  for pair in self.entries {
    if pair.1.segs.length() == 1 && pair.1.segs[0] is Wildcard {
      catch_all_entry = Some(pair)
      continue
    }
    if malformed {
      continue
    }
    let tag_name = pair.0
    let route = pair.1
    let rlen = route.segs.length()
    let has_tail_wildcard = rlen > 0 && route.segs[rlen - 1] is Wildcard
    if has_tail_wildcard {
      if decoded_segs.length() < rlen - 1 {
        continue
      }
    } else if rlen != decoded_segs.length() {
      continue
    }
    let params_map : Map[String, String] = Map([])
    let mut matched = true
    for i, rseg in route.segs {
      match rseg {
        Lit(lit) =>
          if decoded_segs[i] != lit {
            matched = false
            break
          }
        Param(name) => params_map[name] = decoded_segs[i]
        Wildcard => {
          let rest : Array[String] = []
          for j in i..<decoded_segs.length() {
            rest.push(decoded_segs[j])
          }
          params_map["*"] = rest.join("/")
        }
      }
    }
    if matched {
      let mr : MatchedRoute = { tag_name, params_map, search_str, hash_str, }
      match (self.decode)(mr) {
        Some(r) => return Some(r)
        None => ()
      }
    }
  }
  match catch_all_entry {
    Some((tag_name, _)) => {
      let params_map : Map[String, String] = Map([])
      params_map["*"] = decoded_segs.join("/")
      let mr : MatchedRoute = { tag_name, params_map, search_str, hash_str, }
      (self.decode)(mr)
    }
    None => None
  }
}

///|
/// Print a typed route `R` back into its canonical URL string.
pub fn[R] TypedRoutes::print(self : TypedRoutes[R], route : R) -> String {
  let mr = (self.encode)(route)
  for pair in self.entries {
    if pair.0 == mr.tag_name {
      let buf = StringBuilder()
      if pair.1.segs.is_empty() {
        buf.write_string("/")
      } else {
        for rseg in pair.1.segs {
          buf.write_string("/")
          match rseg {
            Lit(lit) => buf.write_string(lit)
            Param(name) =>
              buf.write_string(mr.params_map.get(name).unwrap_or(""))
            Wildcard => buf.write_string(mr.params_map.get("*").unwrap_or(""))
          }
        }
      }
      if mr.search_str != "" {
        buf.write_string("?")
        buf.write_string(mr.search_str)
      }
      if mr.hash_str != "" {
        buf.write_string("#")
        buf.write_string(mr.hash_str)
      }
      return buf.to_string()
    }
  }
  "/"
}

///|
/// Print a typed route `R` to its URL path string (alias for `TypedRoutes::print`, matching upstream `Route.href`).
pub fn[R] TypedRoutes::href(self : TypedRoutes[R], route : R) -> String {
  self.print(route)
}

///|
/// Issue a Router push command to the printed URL of `route`.
pub fn[R, Msg, Env] TypedRoutes::push_cmd(
  self : TypedRoutes[R],
  route : R,
  on_done? : (String) -> Msg,
) -> IssuedCmd[Msg, Env] {
  router_push_cmd(self.print(route), on_done?)
}

///|
/// Issue a Router replace command to the printed URL of `route`.
pub fn[R, Msg, Env] TypedRoutes::replace_cmd(
  self : TypedRoutes[R],
  route : R,
  on_done? : (String) -> Msg,
) -> IssuedCmd[Msg, Env] {
  router_replace_cmd(self.print(route), on_done?)
}

///|
/// Subscribe to router URL changes, emitting `on_route(r)` for matched URLs and ignoring unmatched ones.
pub fn[R, Msg, Env] TypedRoutes::subscription(
  self : TypedRoutes[R],
  on_route : (R) -> Msg,
  key~ : String = "router",
  on_unmatched? : (String) -> Msg,
) -> SubItem[Msg, Env] {
  SubItem::router(key, fn(url) {
    match self.parse(url) {
      Some(r) => Some(on_route(r))
      None =>
        match on_unmatched {
          Some(f) => Some(f(url))
          None => None
        }
    }
  })
}

///|
/// Subscribe to router URL changes, passing `R?` directly to `on_route`.
pub fn[R, Msg, Env] TypedRoutes::subscription_opt(
  self : TypedRoutes[R],
  on_route : (R?) -> Msg,
  key~ : String = "router",
) -> SubItem[Msg, Env] {
  SubItem::router(key, fn(url) { Some(on_route(self.parse(url))) })
}

///|
/// Build a navigation-blocking Subscription (`Router.blocked(key)`) that silently blocks push/replace.
pub fn[Msg, R] router_blocked_sub(key : String) -> SubItem[Msg, R] {
  {
    key: "router-blocked:" + key,
    kind: RouterBlockedSub(fn(_) { None }),
    phantom: None,
  }
}

///|
/// Build a navigation-blocking Subscription (`Router.blocked(key, f)`) that reports each blocked attempt.
pub fn[Msg, R] router_blocked_on_sub(
  key : String,
  on_blocked : (BlockedAttempt) -> Msg,
) -> SubItem[Msg, R] {
  {
    key: "router-blocked:" + key,
    kind: RouterBlockedSub(fn(att) { Some(on_blocked(att)) }),
    phantom: None,
  }
}

///|
/// Subscribe to `router.settled` events (replaying the latest settled navigation, then emitting subsequent settles).
pub fn[Msg, R] router_settled_sub(
  on_settled : (SettledNav) -> Msg,
  key~ : String = "router-settled",
) -> SubItem[Msg, R] {
  { key, kind: RouterSettledSub(on_settled), phantom: None, }
}

///|
/// Hold off navigation settlement (`router_settled_sub`) while this subscription is active (`Router.unsettled`, `#11261`).
/// Release this subscription once destination data finishes loading so the latest navigation settles cleanly.
pub fn[Msg, R] router_unsettled_sub(
  key~ : String = "router-unsettled",
) -> SubItem[Msg, R] {
  { key, kind: RouterUnsettledSub, phantom: None, }
}

///|
/// A single entry on a `RouterStack[R]` (`@effect/ui/RouterStack.Entry`).
#derive(Eq, Debug)
pub(all) struct StackEntry[R] {
  key : String
  route : R
}

///|
/// Immutable screen stack over typed routes `R` (`@effect/ui/RouterStack.Stack`).
#derive(Eq, Debug)
pub struct RouterStack[R] {
  priv next_seq : Int32
  priv stack : Array[StackEntry[R]]
}

///|
/// Create a `RouterStack[R]` seeded with `initial` as the root screen.
pub fn[R] RouterStack::make(initial : R) -> RouterStack[R] {
  { next_seq: 2, stack: [{ key: "screen-1", route: initial, }], }
}

///|
/// Return the currently active top `StackEntry[R]`.
pub fn[R] RouterStack::current(self : RouterStack[R]) -> StackEntry[R] {
  self.stack[self.stack.length() - 1]
}

///|
/// Return the number of screens currently in the stack.
pub fn[R] RouterStack::depth(self : RouterStack[R]) -> Int32 {
  self.stack.length()
}

///|
/// Return `true` when there is a previous screen to pop back to (`depth > 1`).
pub fn[R] RouterStack::can_go_back(self : RouterStack[R]) -> Bool {
  self.stack.length() > 1
}

///|
/// Return a snapshot copy of all entries from root to top.
pub fn[R] RouterStack::entries(self : RouterStack[R]) -> Array[StackEntry[R]] {
  self.stack.copy()
}

///|
/// Push a new screen onto the stack.
pub fn[R] RouterStack::push(self : RouterStack[R], route : R) -> RouterStack[R] {
  let next = self.stack.copy()
  next.push({ key: "screen-" + self.next_seq.to_string(), route, })
  { next_seq: self.next_seq + 1, stack: next, }
}

///|
/// Replace the top screen on the stack with `route`.
pub fn[R] RouterStack::replace(
  self : RouterStack[R],
  route : R,
) -> RouterStack[R] {
  let next = self.stack.copy()
  next[next.length() - 1] = {
    key: "screen-" + self.next_seq.to_string(),
    route,
  }
  { next_seq: self.next_seq + 1, stack: next, }
}

///|
/// Pop the top screen if `can_go_back()` is true; otherwise return unchanged.
pub fn[R] RouterStack::pop(self : RouterStack[R]) -> RouterStack[R] {
  if self.stack.length() <= 1 {
    return self
  }
  let next = self.stack.copy()
  ignore(next.pop())
  { next_seq: self.next_seq, stack: next, }
}

///|
/// Reset the stack to a single root screen `route`.
pub fn[R] RouterStack::reset(
  self : RouterStack[R],
  route : R,
) -> RouterStack[R] {
  {
    next_seq: self.next_seq + 1,
    stack: [{ key: "screen-" + self.next_seq.to_string(), route, }],
  }
}

///|
/// Issue a Router push navigation command to `url`.
pub fn[Msg, R] router_push_cmd(
  url : String,
  on_done? : (String) -> Msg,
) -> IssuedCmd[Msg, R] {
  IssuedCmd::host_effect(
    kind="router_push",
    arg=url,
    on_done=match on_done {
      Some(f) => fn(s) { Some(f(s)) }
      None => fn(_) { None }
    },
  )
}

///|
/// Issue a Router replace navigation command to `url`.
pub fn[Msg, R] router_replace_cmd(
  url : String,
  on_done? : (String) -> Msg,
) -> IssuedCmd[Msg, R] {
  IssuedCmd::host_effect(
    kind="router_replace",
    arg=url,
    on_done=match on_done {
      Some(f) => fn(s) { Some(f(s)) }
      None => fn(_) { None }
    },
  )
}

///|
/// Issue a Router history back command.
pub fn[Msg, R] router_back_cmd(on_done? : (String) -> Msg) -> IssuedCmd[Msg, R] {
  IssuedCmd::host_effect(
    kind="router_back",
    on_done=match on_done {
      Some(f) => fn(s) { Some(f(s)) }
      None => fn(_) { None }
    },
  )
}

///|
/// Issue a Router history forward command.
pub fn[Msg, R] router_forward_cmd(
  on_done? : (String) -> Msg,
) -> IssuedCmd[Msg, R] {
  IssuedCmd::host_effect(
    kind="router_forward",
    on_done=match on_done {
      Some(f) => fn(s) { Some(f(s)) }
      None => fn(_) { None }
    },
  )
}

// ---------------------------------------------------------------------------
// Form Validation (FormRule, FormFieldDef, FormValidator, FormState, FieldView)
// ---------------------------------------------------------------------------

///|
/// Controls when a validated form field begins displaying its validation result.
#derive(Eq, Debug)
pub(all) enum ValidationMode {
  OnSubmit
  OnBlur
  OnChange
}

///|
pub impl Show for ValidationMode with fn output(self, logger) {
  let s = match self {
    OnSubmit => "onSubmit"
    OnBlur => "onBlur"
    OnChange => "onChange"
  }
  logger.write_string(s)
}

///|
/// Derived UI validation state for a form field.
#derive(Eq, Debug)
pub(all) enum FieldView[A] {
  NotValidated(A)
  Validating(A)
  Valid(A)
  Invalid(A, Array[String])
}

///|
pub impl[A : Show] Show for FieldView[A] with fn output(self, logger) {
  match self {
    NotValidated(v) => {
      logger.write_string("NotValidated(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Validating(v) => {
      logger.write_string("Validating(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Valid(v) => {
      logger.write_string("Valid(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Invalid(v, errs) => {
      logger.write_string("Invalid(")
      Show::output(v, logger)
      logger.write_string(", [")
      for i, err in errs {
        if i > 0 {
          logger.write_string(", ")
        }
        Show::output(err, logger)
      }
      logger.write_string("])")
    }
  }
}

///|
/// A validation rule attached to a string form field.
pub struct FormRule {
  priv check : (String) -> String?
}

///|
/// Validate that a field's trimmed length is at least `min`.
pub fn FormRule::min_length(
  min : Int32,
  message~ : String = "Too short",
) -> FormRule {
  {
    check: fn(v) { if v.trim().length() < min { Some(message) } else { None } },
  }
}

///|
/// Validate that a field's trimmed length is at most `max`.
pub fn FormRule::max_length(
  max : Int32,
  message~ : String = "Too long",
) -> FormRule {
  {
    check: fn(v) { if v.trim().length() > max { Some(message) } else { None } },
  }
}

///|
/// Validate a basic email address (`local@domain.tld`).
pub fn FormRule::email(message~ : String = "Invalid email") -> FormRule {
  {
    check: fn(v) {
      let s = v.trim().to_owned()
      match s.find("@") {
        Some(at) if at > 0 => {
          let domain = s[at + 1:].to_owned()
          if domain.contains(".") &&
            !domain.has_prefix(".") &&
            !domain.has_suffix(".") {
            None
          } else {
            Some(message)
          }
        }
        _ => Some(message)
      }
    },
  }
}

///|
/// Construct a custom validation rule returning `Some(error_message)` on failure.
pub fn FormRule::custom(check : (String) -> String?) -> FormRule {
  { check, }
}

///|
/// Definition of a string form field accepted by `FormValidator::make_strings`.
pub struct FormFieldDef {
  priv name : String
  priv required_msg : String?
  priv rules : Array[FormRule]
  priv initial : String
}

///|
/// Declare a string form field with optional `required` message and `rules`.
pub fn form_field(
  name : String,
  required? : String,
  rules~ : ArrayView[FormRule] = [],
  initial~ : String = "",
) -> FormFieldDef {
  let rs : Array[FormRule] = Array(capacity=rules.length())
  for r in rules {
    rs.push(r)
  }
  { name, required_msg: required, rules: rs, initial, }
}

///|
/// Immutable JSON-serializable form state stored inside a component `Model`.
#derive(Eq, Debug, ToJson, @json.FromJson)
pub struct FormState {
  values : Map[String, String]
  touched : Map[String, Bool]
  dirty : Map[String, Bool]
  submitted : Bool
}

///|
/// One derived validation pass over a `FormState`.
pub struct FormReport {
  priv views : Map[String, FieldView[String]]
  priv valid : Bool
}

///|
/// Read the derived `FieldView[String]` for `field_name` from this report.
pub fn FormReport::field_view(
  self : FormReport,
  field_name : String,
) -> FieldView[String] {
  self.views.get(field_name).unwrap_or(NotValidated(""))
}

///|
/// Return whether every field in this validation report is valid.
pub fn FormReport::is_valid(self : FormReport) -> Bool {
  self.valid
}

///|
/// Compiled string form validator supporting `OnSubmit`, `OnBlur`, and `OnChange` modes.
pub struct FormValidator {
  priv fields : Array[FormFieldDef]
  priv mode : ValidationMode
}

///|
/// Build a `FormValidator` from string `FormFieldDef`s and `mode`.
pub fn FormValidator::make_strings(
  fields : ArrayView[FormFieldDef],
  mode~ : ValidationMode = OnBlur,
) -> FormValidator {
  let fs : Array[FormFieldDef] = Array(capacity=fields.length())
  for f in fields {
    fs.push(f)
  }
  { fields: fs, mode, }
}

///|
/// Create the initial untouched `FormState`.
pub fn FormValidator::init(self : FormValidator) -> FormState {
  let values : Map[String, String] = Map([])
  for f in self.fields {
    values[f.name] = f.initial
  }
  { values, touched: Map([]), dirty: Map([]), submitted: false, }
}

///|
/// Update `field` with `value` and mark it dirty.
pub fn FormValidator::change(
  self : FormValidator,
  state : FormState,
  field : String,
  value : String,
) -> FormState {
  ignore(self)
  let values = state.values.copy()
  values[field] = value
  let dirty = state.dirty.copy()
  dirty[field] = true
  { ..state, values, dirty, }
}

///|
/// Mark `field` as blurred/touched.
pub fn FormValidator::blur(
  self : FormValidator,
  state : FormState,
  field : String,
) -> FormState {
  ignore(self)
  let touched = state.touched.copy()
  touched[field] = true
  { ..state, touched, }
}

///|
fn eval_field_errors(f : FormFieldDef, value : String) -> Array[String] {
  let errs : Array[String] = []
  let blank = value.trim().is_empty()
  match f.required_msg {
    Some(msg) if blank => {
      errs.push(msg)
      return errs
    }
    _ => ()
  }
  if !blank || f.required_msg is None {
    for rule in f.rules {
      match (rule.check)(value) {
        Some(msg) => errs.push(msg)
        None => ()
      }
    }
  }
  errs
}

///|
/// Validate `state` and produce a `FormReport` respecting `ValidationMode`.
pub fn FormValidator::validate(
  self : FormValidator,
  state : FormState,
) -> FormReport {
  let views : Map[String, FieldView[String]] = Map(
    [],
    capacity=self.fields.length(),
  )
  let mut all_valid = true
  for f in self.fields {
    let v = state.values.get(f.name).unwrap_or("")
    let errs = eval_field_errors(f, v)
    if !errs.is_empty() {
      all_valid = false
    }
    let show_result = if state.submitted {
      true
    } else {
      match self.mode {
        OnSubmit => false
        OnBlur => state.touched.get(f.name).unwrap_or(false)
        OnChange =>
          state.dirty.get(f.name).unwrap_or(false) ||
          state.touched.get(f.name).unwrap_or(false)
      }
    }
    if !show_result {
      views[f.name] = NotValidated(v)
    } else if errs.is_empty() {
      views[f.name] = Valid(v)
    } else {
      views[f.name] = Invalid(v, errs)
    }
  }
  { views, valid: all_valid, }
}

///|
/// Mark `state` as submitted and return `(next_state, is_valid)`.
pub fn FormValidator::submit(
  self : FormValidator,
  state : FormState,
) -> (FormState, Bool) {
  let next : FormState = { ..state, submitted: true, }
  let report = self.validate(next)
  (next, report.valid)
}

///|
/// Convenience helper returning `FieldView[String]` for one field.
pub fn FormValidator::field_view(
  self : FormValidator,
  state : FormState,
  field : String,
) -> FieldView[String] {
  self.validate(state).field_view(field)
}

// ---------------------------------------------------------------------------
// Document Head Entries
// ---------------------------------------------------------------------------

///|
/// Declarative document `<head>` entry collected during SSR or mounted updates.
#derive(Eq, Debug)
pub(all) enum HeadEntry {
  Title(String)
  Meta(name~ : String, content~ : String)
  Link(rel~ : String, href~ : String)
}

///|
/// Declare a document `<title>` head entry.
pub fn head_title(title : String) -> HeadEntry {
  Title(title)
}

///|
/// Declare a `<meta name="..." content="...">` head entry.
pub fn head_meta(name~ : String, content~ : String) -> HeadEntry {
  Meta(name~, content~)
}

///|
/// Declare a `<link rel="..." href="...">` head entry.
pub fn head_link(rel~ : String, href~ : String) -> HeadEntry {
  Link(rel~, href~)
}
