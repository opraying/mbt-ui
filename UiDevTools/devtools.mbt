/// - **Overlay**: schema — Pure-MoonBit Model JSON structural diff and MountedTree causal Inspector.

///|
/// Structural JSON difference kind emitted by `diff_json`.
#derive(Eq, Debug)
pub(all) enum DiffKind {
  Added(Json)
  Removed(Json)
  Changed(Json, Json)
}

///|
pub impl Show for DiffKind with fn output(self, logger) {
  match self {
    Added(v) => {
      logger.write_string("Added(")
      logger.write_string(v.stringify())
      logger.write_string(")")
    }
    Removed(v) => {
      logger.write_string("Removed(")
      logger.write_string(v.stringify())
      logger.write_string(")")
    }
    Changed(before, after) => {
      logger.write_string("Changed(")
      logger.write_string(before.stringify())
      logger.write_string(" -> ")
      logger.write_string(after.stringify())
      logger.write_string(")")
    }
  }
}

///|
/// Single path-addressed entry in a JSON diff.
#derive(Eq, Debug)
pub struct DiffEntry {
  priv path_val : String
  priv kind_val : DiffKind
}

///|
/// Return the dotted/indexed JSON path of this diff entry.
pub fn DiffEntry::path(self : DiffEntry) -> String {
  self.path_val
}

///|
/// Return the `DiffKind` of this diff entry.
pub fn DiffEntry::kind(self : DiffEntry) -> DiffKind {
  self.kind_val
}

///|
fn join_path(prefix : String, key : String) -> String {
  if prefix == "" {
    key
  } else {
    prefix + "." + key
  }
}

///|
fn collect_diff(
  path : String,
  before : Json,
  after : Json,
  out : Array[DiffEntry],
) -> Unit {
  if before == after {
    return
  }
  match (before, after) {
    (Object(bm), Object(am)) => {
      let keys : Array[String] = []
      for k, _ in bm {
        keys.push(k)
      }
      for k, _ in am {
        if !bm.contains(k) {
          keys.push(k)
        }
      }
      keys.sort_by(fn(a, b) { a.lexical_compare(b) })
      for k in keys {
        let next_path = join_path(path, k)
        match (bm.get(k), am.get(k)) {
          (Some(bv), Some(av)) => collect_diff(next_path, bv, av, out)
          (Some(bv), None) =>
            out.push({ path_val: next_path, kind_val: Removed(bv), })
          (None, Some(av)) =>
            out.push({ path_val: next_path, kind_val: Added(av), })
          (None, None) => ()
        }
      }
    }
    (Array(ba), Array(aa)) => {
      let max_len = if ba.length() > aa.length() {
        ba.length()
      } else {
        aa.length()
      }
      for i in 0..<max_len {
        let next_path = path + "[\{i}]"
        if i >= ba.length() {
          out.push({ path_val: next_path, kind_val: Added(aa[i]), })
        } else if i >= aa.length() {
          out.push({ path_val: next_path, kind_val: Removed(ba[i]), })
        } else {
          collect_diff(next_path, ba[i], aa[i], out)
        }
      }
    }
    _ => out.push({ path_val: path, kind_val: Changed(before, after), })
  }
}

///|
/// Compute a deterministic structural diff between two `Json` snapshots.
pub fn diff_json(before : Json, after : Json) -> Array[DiffEntry] {
  let out : Array[DiffEntry] = []
  collect_diff("", before, after, out)
  out
}

///|
/// Pure-MoonBit DevTools inspector attached to a live `@Ui.MountedTree`.
pub struct Inspector[Model, Msg] {
  priv tree : @Ui.MountedTree[Model, Msg]
}

///|
/// Attach a read-only `Inspector` to a mounted component tree.
pub fn[Model, Msg] Inspector::attach(
  tree : @Ui.MountedTree[Model, Msg],
) -> Inspector[Model, Msg] {
  { tree, }
}

///|
/// Capture the current dehydrated JSON state snapshot (`models` + `"~query"`).
pub fn[Model, Msg] Inspector::snapshot_json(
  self : Inspector[Model, Msg],
) -> Json {
  self.tree.export_state_json()
}

///|
/// Compute the structural JSON diff between a `previous` snapshot and the current tree state.
pub fn[Model, Msg] Inspector::diff_since(
  self : Inspector[Model, Msg],
  previous : Json,
) -> Array[DiffEntry] {
  diff_json(previous, self.tree.export_state_json())
}

///|
/// Return a copy of all causal `MessageLogEntry` records on the underlying runtime.
pub fn[Model, Msg] Inspector::log_entries(
  self : Inspector[Model, Msg],
) -> Array[@Ui.MessageLogEntry] {
  self.tree.runtime().log_entries()
}

///|
/// Return the number of causal `MessageLogEntry` records observed so far.
pub fn[Model, Msg] Inspector::log_count(self : Inspector[Model, Msg]) -> Int32 {
  self.tree.runtime().log_count()
}
