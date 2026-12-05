# apps/npm

The MoonBit side of the npm package `@moonrockz/diagrams`. This module is not
published to mooncakes.io. The openspec change `publish-npm-package` has the design.

| Path | Contents |
| --- | --- |
| `binding.json` | The entry points of the package and the library functions of each |
| `facade` | Adapter functions for a library function whose parameters do not map, such as `render_svg` with a renderer object |
| `codec` | The generated codecs and operations (`binding.generated.mbt`) and the hand-written JSON helpers (`json.mbt`) |
| `mermaid` | The foreign-library entry package of `@moonrockz/diagrams/mermaid`, with the generated exports |
| `oracle` | A native executable that writes the expected result of each operation for each parity fixture |
| `package` | The package directory: `package.json`, the generated root entry point, wrapper and types, `runtime.js`, the npm `README.md` and `NOTICE` |
| `tests` | The Node.js tests, the parity fixtures and the measurement script |
| `tests/consumer` | The strict TypeScript consumer: the examples of the README and `docs/npm`, the files in `errors` that must not compile, the fresh consumer scenarios and the browser test |
| `third_party` | License files of dependencies that are not in the repository, which the build copies into the package |

## Tasks

- `mise run npm:generate` writes the codec, the exports, the wrapper and the types from
  the interfaces of the packages that `binding.json` reaches.
  `mise run validate:npm-binding` fails when a generated file is not current.
- `mise run npm:build` builds each entry package for the `js` target and copies the
  module to `package/<entry>.core.js`. It copies the license files and writes the root
  entry point `package/index.js` with the version of `package/package.json` and the
  library version of the root `moon.mod`. These files are not tracked.
- `mise run test:npm` builds the package, type-checks and runs the TypeScript consumer,
  checks the example blocks of the README and `docs/npm` against the example files,
  builds the oracle, writes the oracle results and runs the Node.js tests.
- `mise run test:npm-consumer` packs the package, checks the allow-list and the 2 MB
  budget, installs the tarball in an empty project without the network, runs the
  scenarios on Node.js 20 and the pinned Node.js, type-checks the examples against the
  installed package and renders a diagram in Chromium.

An example block in a document is a fenced block after a line
`<!-- example: NAME.ts -->`; it must be equal to `tests/consumer/examples/NAME.ts`.

`MEASUREMENTS.md` has the size and the cost of the JSON step.
