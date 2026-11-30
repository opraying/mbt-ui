# opraying/ui

Pure-MoonBit UI framework (`native + js` zero-FFI core + `opraying/js` Web DOM host).

> **Note**: The TypeScript `@effect/ui*` MoonBit binding has moved to [`opraying/effect-ui`](https://github.com/opraying/mbt-effect-ui). This repository (`opraying/ui`) is the first-party pure-MoonBit UI framework combining `opraying/reactive`-backed Fractal TEA & fine-grained DOM bindings, `moonbitlang/core/async` structured cancellation, SWR queries, HTML SSR, zero-FFI testing, and Browser DOM reconciliation over `opraying/js`.

## Quick Start

```bash
./scripts/ui-build.sh check
./scripts/ui-build.sh test
./scripts/ui-build.sh run examples/hello
./scripts/ui-build.sh browser-e2e
```

## Documentation

- [`AGENTS.md`](AGENTS.md) — Contributor & agent invariants and forced CLI recipes.
- [`BUILD.md`](BUILD.md) — Build, test, and consumer SDK packaging cookbook.
- [`CHANGELOG.md`](CHANGELOG.md) — Release history.

## License

Apache-2.0 (`LICENSE`).
