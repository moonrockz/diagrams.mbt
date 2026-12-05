# apps/npm

The MoonBit side of the npm packages `@moonrockz/diagrams` (compiled to JavaScript) and
`@moonrockz/diagrams-wasm` (compiled to WebAssembly). This module is not published to
mooncakes.io. The openspec change `publish-npm-package` has the design of the binding,
and the change `add-npm-wasm-entry` has the design of the WebAssembly package.

| Path | Contents |
| --- | --- |
| `binding.json` | The entry points of the packages and the library functions of each |
| `facade` | Adapter functions for a library function whose parameters do not map, such as `render_svg` with a renderer object |
| `codec` | The generated codecs and operations (`binding.generated.mbt`) and the hand-written JSON helpers (`json.mbt`) |
| `mermaid` | The foreign-library entry package of the entry point `mermaid`, with the generated exports. It builds for `js` and for `wasm-gc`; the `#export_name` lines are the export list of both |
| `oracle` | A native executable that writes the expected result of each operation for each parity fixture |
| `package` | The package `@moonrockz/diagrams`: `package.json`, the generated root entry point types, the generated wrapper and types of each entry point (`<entry>.js`, `<entry>.d.ts`), `runtime.js`, the npm `README.md` and `NOTICE` |
| `package-wasm` | The package `@moonrockz/diagrams-wasm`: its `package.json`, `README.md` and `NOTICE`. The build writes the rest |
| `wasm` | `core.template.js`, the template of the WebAssembly core `package-wasm/<entry>.core.js` |
| `tests` | The Node.js tests (`mermaid.test.mjs` for each package, `wasm-runtime.test.mjs` for the runtime error of the WebAssembly package), the parity fixtures and the measurement scripts (`measure.mjs`, `measure-wasm.mjs`, `measure-wasm-browser.mjs`) |
| `tests/consumer` | The strict TypeScript consumer: the examples of the READMEs and `docs/npm` (`wasm-*.ts` for the WebAssembly package), the files in `errors` that must not compile, the fresh consumer scenarios, the runtime error check and the browser test |
| `third_party` | License files of dependencies that are not in the repository, which the build copies into the packages |

## Tasks

- `mise run npm:generate` writes the codec, the exports, the wrapper and the types from
  the interfaces of the packages that `binding.json` reaches.
  `mise run validate:npm-binding` fails when a generated file is not current.
- `mise run validate:npm-versions` fails when the two packages have different versions.
  The version of `package/package.json` is the source.
- `mise run npm:build` checks the versions and builds each entry package for the `js`
  target and copies the module to `package/<entry>.core.js`. It builds each entry
  package for the `wasm-gc` target, optimizes the module with the pinned `wasm-opt`
  (Binaryen) into `_build/npm/<entry>.wasm`, writes `package-wasm/<entry>.core.js` from
  `wasm/core.template.js` with the gzip of the module as base64, and copies the wrapper,
  the types and the runtime of `package` into `package-wasm`. It copies the license
  files into both and writes the root entry point `index.js` of each with the package
  version and the library version of the root `moon.mod`. These files are not tracked.
- `mise run test:npm` builds the packages, type-checks and runs the TypeScript consumer,
  checks the example blocks of the READMEs and `docs/npm` against the example files,
  builds the oracle, writes the oracle results and runs the Node.js tests once for each
  package (`DIAGRAMS_NPM_PACKAGE` is `package`, then `package-wasm`).
- `mise run test:npm-consumer` packs each package and checks its allow-list and its
  budget (2 MB for `@moonrockz/diagrams`, 1.5 MB for `@moonrockz/diagrams-wasm`). It
  installs each tarball alone in an empty project without the network, runs the
  scenarios on the lowest Node.js of the package (20.20.2 and 24.0.0) and on the pinned
  Node.js, type-checks the examples of the package against it and renders a diagram in
  Chromium. It checks that Node.js 20 and 22 get the error of the WebAssembly package,
  and that the JavaScript package works on both.

An example block in a document is a fenced block after a line
`<!-- example: NAME.ts -->`; it must be equal to `tests/consumer/examples/NAME.ts`.

`MEASUREMENTS.md` has the size and the cost of the JSON step, and the size, time and
runtime support of the WebAssembly build.
