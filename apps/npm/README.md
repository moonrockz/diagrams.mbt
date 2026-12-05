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
| `package` | The package directory: `package.json`, the generated wrapper and types, and `runtime.js` |
| `tests` | The Node.js tests, the parity fixtures and the measurement script |

## Tasks

- `mise run npm:generate` writes the codec, the exports, the wrapper and the types from
  the interfaces of the packages that `binding.json` reaches.
  `mise run validate:npm-binding` fails when a generated file is not current.
- `mise run npm:build` builds each entry package for the `js` target and copies the
  module to `package/<entry>.core.js`.
- `mise run test:npm` builds the package and the oracle, writes the oracle results
  and runs the Node.js tests.

`MEASUREMENTS.md` has the size and the cost of the JSON step.
