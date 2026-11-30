# Changelog

## 0.3.0 — 2026-11-30

- **Breaking**:
  - Replaced internal duplicate signal graph in `Ui/signal.mbt` with `opraying/reactive@0.1.0` (`pub using @Reactive`), exposing `ReadSignal`, `LazyMemo`, `PathStore`/`PathNode`/`PathStep`/`PathVal`, `ContextKey`, `Owner::{park, unpark, is_parked}`, `NodeInfo`, `Stats`, `Kind`, `reconcile_keyed`, and `longest_increasing_subsequence`.
  - Extended `VNode::Element` and `RenderedNode::RElement` with `dyn_attrs~ : Array[(String, () -> String)]` and added `RenderedNode::RDynText(() -> String)`.
- **Added**:
  - `ViewBuilder::dyn_attr` and `ViewCtx::read(ReadSignal[T])` for fine-grained reactive attributes and read-only signal views.
  - Per-node `dyn_owner : @Reactive.Owner?` on `UiDom` `LiveElemState` and `LiveTextState`, binding `FDynText` and `dyn_attrs` directly to `@Reactive.Graph::render_effect` for O(1) DOM updates (including zero-write SSR hydration) without full VDOM re-renders, with deterministic disposal on node replacement/unmount.
  - Per-component `@Reactive.Owner` roots in `MountedTree::mount`, `mount_comp_instance`, and `mount_emit_instance`: `keep_alive` parks offscreen child owners (`Owner::park()`), revives them on re-entry (`Owner::unpark()`), and `keep_alive_where` / unmount cleanly disposes owners and reclaims graph slots.

## 0.2.0 — 2026-11-30

- **Added**:
  - `Ui`: `SharedSlot[S, InMsg]` (`SharedSlot::make`, `SharedSlot::bind`, `ViewCtx::read_shared`, `ViewCtx::read_shared_select`, `send_shared`, `RuntimeContext::provide_shared`), `ViewCtx::keep_alive_where` conditional eviction, `props_eq?` child render memoization, full-tree nested `models[path]` SSR dehydration/hydration (including `UiEmitComp`), and `RuntimeContext::log_entries`.
  - `UiHtml`: Pure-MoonBit zero-XSS CommonMark renderer (`markdown_to_view`, `markdown_is_allowed_url`), `parse_rect_wire` for real `html_measure` `DOMRect` decoding, and table/code/blockquote/details/fieldset/SVG builders.
  - `UiKit`: `roving_next_index` keyboard navigation across `kit_tabs`, `kit_radio_group`, and `kit_select`; `top_layer~` option on `kit_dialog`; plus headless ARIA `kit_alert_dialog`, `kit_menu`, and `kit_combobox`.
  - `UiTesting`: `TestRoot::press_key`, `mount_scene`, and `TestRoot::provide_shared` with automatic dirty refresh.
  - `UiDevTools` (new `native+js` zero-FFI package): deterministic structural JSON `diff_json` (`DiffKind`, `DiffEntry`) and `Inspector` over `MountedTree`.
  - `examples/tasks/ssr` (`native+js` native binary SSR) + `examples/tasks/client` (`js` zero-bundler ES module client) and Real Headless Chromium E2E (`scripts/test-browser-e2e.sh`, wired into `ui-build.sh browser-e2e` and `ci.sh`).
- **Fixed / Improved**:
  - `UiDom`: Replaced destructive re-renders with an in-place keyed DOM reconciler + zero-destroy SSR hydration walker (preserving DOM node identity & `<input>` focus/selection across typing), SVG `create_element_ns`, top-layer `<dialog popover="manual">` `showPopover()`/`hidePopover()` + document-level `Escape` routing, real `get_bounding_client_rect()` `html_measure`, and same-origin `<a href>` click interception for `BrowserRouter`.
  - `Ui`: Ordered `HostEffect` `router_push`/`router_replace` before `notify_url`, and flushed DOM commits before running post-commit `html_focus`/`html_blur`/`html_measure` host effects.

## 0.1.0 — 2026-11-30

- **Added**:
  - Pure-MoonBit `opraying/ui` (`0.1.0`) 5-package SDK aligned 1:1 with `opraying/effect-ui`:
    - `Ui` (`native+js`, zero FFI): push-pull `Signal`/`Graph`, zero-FFI `SlotKey`/`Dyn`, phantom `NoEnv`/`Provided[S]`/`Layer`, `Codec::json()`, `AsyncResult`, `PubSub`, fluent `ViewBuilder`/`ViewNode`/`ViewCtx`/`ElemRef`, `CmdDef`/`CmdService` (`Concurrent|Switch|Queue`), `QueryKey`/`BoundQuery`/`QuerySlot`, `SubItem`, `UiComp`/`UiEmitComp`/`MountedTree`, `TypedRoutes`, `FormValidator`/`FormState`/`FieldView`, `Head`.
    - `UiHtml` (`native+js`, zero FFI): `html_component`, `html_emit_component`, HTML5 builders, `html_focus`/`blur`/`measure`, and streaming SSR `render_to_html` + safe JSON/`"~query"` dehydration.
    - `UiKit` (`native+js`, zero FFI): `kit_button`, `kit_input`, 13 headless ARIA parts widgets, `TypeaheadState`, `virtual_list_window`.
    - `UiTesting` (`native+js`, zero FFI): synchronous `StoryCursor` and in-memory `TestRoot` + semantic `Locator`s.
    - `UiDom` (`js`, over `opraying/js@0.2.0`): `mount_in_element`, `mount_by_id`, `hydrate_by_id`, `hydrate_or_mount_by_id` (zero-refetch SSR hydration), DOM events, `ElemRef` focus/blur, and History `popstate` router.
  - Ported flagship `examples/tasks` reference app (`native+js`, SSR + hydration + full `TestHost` flow).
  - Unified `scripts/ui-build.sh`, `scripts/ci.sh`, `scripts/pack-sdk.sh`, `scripts/test-sdk-consumer.sh`, `scripts/check-tree.sh`, `scripts/check-fmt.sh`, `scripts/new-app.sh`, and `scripts/api-snapshot.sh`.
