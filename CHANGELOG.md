# Changelog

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
