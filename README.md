# opraying/ui

A UI framework for MoonBit, on `native` and `js`. The core has no FFI. The browser host is a separate `js` package that calls `opraying/js`.

Components, views, queries, and routers follow the same shape as `opraying/effect-ui`, without a JavaScript UI runtime. Reactivity comes from `opraying/reactive`. Native windows are `opraying/ui-native`.

## Scripts

`./scripts/ui-build.sh` is the entry point: `check` and `test`. `./scripts/ci.sh` is the full gate. `./scripts/new-app.sh` scaffolds an example. Commands and invariants are in `AGENTS.md`.

## Design

A view is data. A component updates a model and returns the next view. Signals from `opraying/reactive` patch a mounted node in place, so a text change does not rebuild the tree. The headless kit draws no pixels. A host, DOM or native, interprets the view.

## Example

`examples/hello` is the module smoke test. `examples/tasks` is a task list with server rendering and a client. A program starts by naming the UI package:

```moonbit
fn main {
  println("opraying/ui")
}
```

Run `moon run examples/hello` on `native` or `js`. The task example is the one to read for routes, views, and hydration.

## Packages

`Ui` is the kernel: views, commands, queries, router, and virtualizer. `UiHtml` is HTML and markdown. `UiKit` is the headless widgets. `UiTesting` and `UiDevTools` run without a browser. `UiDom` mounts into a document and is `js` only.

## License

Apache-2.0. Copyright the opraying contributors.
