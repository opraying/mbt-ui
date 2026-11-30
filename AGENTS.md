# ui (`mbt-ui`)

Pure-MoonBit UI framework (`opraying/ui`, `0.1.0`): zero-FFI `native+js` core kernel + `opraying/js` Web DOM host (`supported_targets = "js"`).

## Layout

| Path | Role |
| --- | --- |
| `Ui/` | Core pure-MoonBit UI kernel (`supported_targets = "native+js"`, zero FFI): `Signal`/`Graph`, `SlotKey`/`Dyn`, `Layer`/`NoEnv`/`Provided`, `Codec`, `AsyncResult`, `PubSub`, `ViewBuilder`/`ViewNode`/`ViewCtx`, `CmdDef`/`CmdService`, `QueryKey`/`BoundQuery`/`QuerySlot`, `SubItem`, `UiComp`/`UiEmitComp`/`MountedTree`, `TypedRoutes`, `FormValidator`, `Head`. |
| `UiHtml/` | HTML5 component/element builders, `html_focus`/`html_blur`/`html_measure`, streaming SSR `render_to_html` & JSON/`"~query"` dehydration (`native+js`). |
| `UiKit/` | `kit_button`, `kit_input`, 13 headless ARIA parts helpers, `TypeaheadState`, `virtual_list_window` (`native+js`). |
| `UiTesting/` | Synchronous `StoryCursor` and in-memory `TestRoot` + semantic `Locator`s (`native+js`). |
| `UiDom/` | Browser DOM host (`mount_in_element`, `mount_by_id`, `hydrate_by_id`, `hydrate_or_mount_by_id`, `BrowserRouter`) over `opraying/js@0.2.0` (`supported_targets = "js"`). |
| `examples/` | Runnable sample apps (`examples/hello`, `examples/tasks`). |
| `scripts/` | `ui-build.sh`, `ci.sh`, `check-tree.sh`, `check-fmt.sh`, `pack-sdk.sh`, `test-sdk-consumer.sh`, `new-app.sh`, `api-snapshot.sh`. |

## Invariants

- **Strict target isolation**: Core packages (`supported_targets = "native+js"`) MUST contain zero `extern` FFI declarations and zero `opraying/js` imports, compiling and passing tests cleanly on both `--target native` and `--target js`.
- **Browser host isolation**: Browser DOM packages declare `supported_targets = "js"` and use typed `opraying/js` APIs only.
- **No generated TypeScript or JavaScript in git**: `check-tree.sh` rejects any `.ts`/`.js`/`.mts`/`.cjs` files.
- **Single-process checking**: `./scripts/ui-build.sh check` runs ONE `moon check --deny-warn` per target (`native`, `js`), never per-package loops.
- **No machine-local paths**: Resolve tools via `PATH`, `MOON_HOME`, and `API_BASELINE_DIR`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Regenerate / stamp one package | `./scripts/ui-build.sh generate <Pkg> --with-deps` then `check` | per-pkg loops; `ci.sh` |
| R2 | Regenerate / stamp all packages | `./scripts/ui-build.sh generate` then `check` | manual `_build` deletes |
| R3 | Whole-module 0-warning check (`native` + `js`) | `./scripts/ui-build.sh check` | `for p in ...; moon check` |
| R4 | Package unit tests (debug and release) | `./scripts/ui-build.sh test` / `test --release` | skipping either target |
| R5 | Tree, formatting, and packaging checks | `./scripts/check-tree.sh`, `./scripts/ui-build.sh fmt-check`, `./scripts/ui-build.sh publish-check` | skipping `--check` |
| R6 | Full CI gate (**once** at end) | `./scripts/ci.sh` | running `ci.sh` per save |
| R7 | Consumer SDK tarball & standalone smoke | `./scripts/ui-build.sh pack --check` and `./scripts/test-sdk-consumer.sh` | packing without `--check` |
| R14 | Force generate hook | `./scripts/ui-build.sh generate --force` | `rm -rf _build` |
| R15 | Targeted generate hook | `./scripts/ui-build.sh generate <Pkg>` | ad-hoc scripts |

## Emitter and Performance Guardrails

- **Write-if-changed**: Pure-MoonBit source tree (no codegen emitter); keep `moon info` and `moonfmt` idempotent so warm `moon check` stays incremental.
- **Regression check**: After modifying build or packaging scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.
