# Proposal

## Why

The npm package `@moonrockz/diagrams` has one build: the MoonBit `js` target. Its
Mermaid module is 9.2 MB of JavaScript (1.1 MB after gzip), and a host must parse
and compile all of it before the first call. The library also builds for the
`wasm-gc` target. A WebAssembly module of the same code can be smaller and faster to
load and to run, and it is the form that the owner asked for when the npm work
started. Change `publish-npm-package` put a WebAssembly build out of scope for the
first release. That release is now on the registry (0.1.0 and 0.1.1), so the next
step can add the second build on the same binding. The owner wants the two builds as
two packages: a pure JavaScript package and a WebAssembly package.

## What Changes

- Add the npm package `@moonrockz/diagrams-wasm`. Its entry point
  `@moonrockz/diagrams-wasm/mermaid` gives the same functions, the same TypeScript
  types and the same results as `@moonrockz/diagrams/mermaid`, from a `wasm-gc` build
  of the same MoonBit entry package. The package is self-contained: it has no
  dependency, also not on `@moonrockz/diagrams`. The package `@moonrockz/diagrams`
  does not change and stays pure JavaScript.
- Give both packages one version, and release them together.
- Make the WebAssembly entry point ready at import. A caller calls the same
  synchronous functions as with the JavaScript entry point, with no separate
  initialization call.
- Give the WebAssembly package its own minimum runtime versions. On a runtime
  without a WebAssembly feature that it needs, the import fails with an error that
  names the missing feature and the package `@moonrockz/diagrams`. The JavaScript
  package keeps Node.js 20 as its minimum.
- Extend the generator, the parity tests, the fresh-consumer test, the browser test
  and the size budgets to the new package, and make the Release workflow publish
  each package.
- Measure the `wasm-gc` build against the `js` build before the full work: size,
  load time, speed of each operation and runtime support. The owner decides from the
  measurements if the change continues past its first task group.
- Document the WebAssembly entry point in the package README and in `docs/npm`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `npm-package`: add the WebAssembly package with parity to the JavaScript
  package, its runtime requirements and the shared version, and extend the
  verification before publication and the publication to it.

## Out of Scope

- The npm release of both packages. That is a separate pull request that the owner
  approves; the expected version is 0.2.0, the first version of
  `@moonrockz/diagrams-wasm`.
- A change to the JavaScript entry point, to its minimum Node.js version or to its
  results. A later change can make WebAssembly the default if the measurements
  support it.
- WebAssembly entry points for formats other than Mermaid, and new operations.
- The `wasm` (linear memory) target and a WASI build.
- Changes to the published MoonBit modules or to the Python package.

## Tracking

The owner asked for the WebAssembly build on 2026-12-05, after the npm releases
0.1.0 and 0.1.1, and approved this change on the same day. Epic `diagrams-no5` tracks
the change, with one story for each numbered task group (`diagrams-no5.1` to
`diagrams-no5.5`). `tasks.md` records the IDs; each story depends on the one before
it. Group 1 ends at an owner decision: the later groups start only if the owner
accepts the measurements. On 2026-12-05, after group 2, the owner changed the packaging from
one package with the entry point `@moonrockz/diagrams/mermaid/wasm` to two packages;
story `diagrams-no5.5` was added for the Release workflow. Archive the change in the
pull request of the last task group. Close and sync the stories only after the
merge, with the pull request and the merge SHA.

## Impact

- `apps/npm/mermaid/moon.pkg` gets a `wasm-gc` link configuration.
- A new package directory `apps/npm/package-wasm` with its `package.json`, README
  and NOTICE. `scripts/npm-package.mbtx` builds the WebAssembly module into it and
  copies the shared wrapper, types and runtime of `apps/npm/package`.
- `scripts/test-npm-consumer.mbtx` packs and checks each package with its own
  allow-list and budget. The Node.js tests in `apps/npm/tests` and the browser test
  get the new package.
- `.github/workflows/release.yml`, `.github/workflows/npm-package.yml` and the
  release plan script publish each package. The workflow name, the environment `npm`
  and the name `@moonrockz/diagrams` do not change. The first publication of
  `@moonrockz/diagrams-wasm` uses the organization secret `NPM_TOKEN`, because npm
  configures a trusted publisher only for a package that exists; then the owner adds
  its trusted publisher and a follow-up pull request removes the token.
- `apps/npm/package/README.md`, the README of the new package, `docs/npm`,
  `apps/npm/README.md`, `AGENTS.md`, `CONTRIBUTING.md` and `CHANGELOG.md`.
- No change to the public MoonBit APIs, to rendered output, to the package
  `@moonrockz/diagrams` or to the Python package.
