/// - **Overlay**: builder-values — Pure-MoonBit route pattern matching (`UiRoute`, `TypedRoutes`), form validation (`FormValidator`, `FormState`, `FieldView`), and document `Head` metadata.

///|
priv enum RouteSeg {
  Lit(String)
  Param(String)
}

///|
/// A typed route pattern created with `UiRoute::make` (e.g. `"/tasks/:id"`).
pub struct UiRoute {
  priv pattern : String
  priv segs : Array[RouteSeg]
}

///|
fn split_path_segments(path : String) -> Array[String] {
  let clean = match path.find("?") {
    Some(i) => path[:i].to_owned()
    None =>
      match path.find("#") {
        Some(i) => path[:i].to_owned()
        None => path
      }
  }
  let out : Array[String] = []
  for part in clean.split("/") {
    let s = part.to_owned()
    if s != "" {
      out.push(s)
    }
  }
  out
}

///|
/// Create a route pattern (`UiRoute::make("/items/:id", param_names=["id"])`).
pub fn UiRoute::make(
  path : String,
  param_names~ : ArrayView[String] = [],
) -> UiRoute {
  ignore(param_names)
  let raw_segs = split_path_segments(path)
  let segs : Array[RouteSeg] = Array(capacity=raw_segs.length())
  for s in raw_segs {
    if s.has_prefix(":") && s.length() > 1 {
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
pub fn[R] TypedRoutes::parse(self : TypedRoutes[R], url : String) -> R? {
  let segs = split_path_segments(url)
  let (search_str, hash_str) = extract_search_and_hash(url)
  for pair in self.entries {
    let tag_name = pair.0
    let route = pair.1
    if route.segs.length() != segs.length() {
      continue
    }
    let params_map : Map[String, String] = Map([])
    let mut matched = true
    for i, rseg in route.segs {
      match rseg {
        Lit(lit) =>
          if segs[i] != lit {
            matched = false
            break
          }
        Param(name) => params_map[name] = segs[i]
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
  None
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
  let trimmed = value.trim().to_owned()
  match f.required_msg {
    Some(msg) if trimmed == "" => {
      errs.push(msg)
      return errs
    }
    _ => ()
  }
  if trimmed != "" || f.required_msg is None {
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
  let views : Map[String, FieldView[String]] = Map([])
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
