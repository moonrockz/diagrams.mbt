# Proposal

## Why

The npm package `@moonrockz/diagrams` has one build: the MoonBit `js` target. Its
Mermaid module is 9.2 MB of JavaScript (1.1 MB after gzip), and a host must parse
and compile all of it before the first call. The library also builds for the
`wasm-gc` target. A WebAssembly module of the same code can be smaller and faster to
load and to run, and it is the form that the owner asked for when the npm work
started. Change `publish-npm-package` put a WebAssembly build out of scope for the
first release. That release is now on the registry (0.1.0 and 0.1.1), so the next
step can add the second build on the same binding.

## What Changes

- Add the entry point `@moonrockz/diagrams/mermaid/wasm`. It gives the same
  functions, the same TypeScript types and the same results as
  `@moonrockz/diagrams/mermaid`, from a `wasm-gc` build of the same MoonBit entry
  package. The entry point `@moonrockz/diagrams/mermaid` does not change.
- Make the WebAssembly entry point ready at import. A caller calls the same
  synchronous functions as with the JavaScript entry point, with no separate
  initialization call.
- Give the WebAssembly entry point its own minimum runtime versions. On a runtime
  without WebAssembly garbage collection, the import fails with an error that names
  the missing feature. The JavaScript entry point keeps Node.js 20 as its minimum.
- Extend the generator, the parity tests, the fresh-consumer test, the browser test
  and the size budget to the new entry point.
- Measure the `wasm-gc` build against the `js` build before the full work: size,
  load time, speed of each operation and runtime support. The owner decides from the
  measurements if the change continues past its first task group.
- Document the WebAssembly entry point in the package README and in `docs/npm`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `npm-package`: add the WebAssembly entry point with parity to the JavaScript
  entry point and its runtime requirements, and extend the verification before
  publication to it.

## Out of Scope

- The npm release that contains the new entry point. That is a separate pull
  request that the owner approves; the expected version is 0.2.0.
- A change to the JavaScript entry point, to its minimum Node.js version or to its
  results. A later change can make WebAssembly the default if the measurements
  support it.
- WebAssembly entry points for formats other than Mermaid, and new operations.
- The `wasm` (linear memory) target and a WASI build.
- A separate npm package for the WebAssembly build.
- Changes to the published MoonBit modules or to the Python package.

## Tracking

The owner asked for the WebAssembly build on 2026-12-05, after the npm releases
0.1.0 and 0.1.1, and approved this change on the same day. Epic `diagrams-no5` tracks
the change, with one story for each numbered task group (`diagrams-no5.1` to
`diagrams-no5.4`). `tasks.md` records the IDs; each story depends on the one before
it. Group 1 ends at an owner decision: the later groups start only if the owner
accepts the measurements. Archive the change in the
pull request of the last task group. Close and sync the stories only after the
merge, with the pull request and the merge SHA.

## Impact

- `apps/npm/mermaid/moon.pkg` (or a new entry package next to it) gets a `wasm-gc`
  link configuration with the exported functions.
- `scripts/npm-binding.mbtx` writes a second wrapper; `scripts/npm-package.mbtx`
  builds and copies the WebAssembly module.
- `apps/npm/package/package.json` gets the export `./mermaid/wasm` and new files in
  its allow-list. The size budget changes to include the new module.
- `scripts/test-npm-consumer.mbtx`, the Node.js tests in `apps/npm/tests` and the
  browser test get the new entry point.
- `apps/npm/package/README.md`, `docs/npm`, `apps/npm/README.md` and `CHANGELOG.md`.
- No change to the public MoonBit APIs, to rendered output, to the Release workflow
  or to the Python package.
