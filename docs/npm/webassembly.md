---
title: JavaScript with WebAssembly
summary: Use @moonrockz/diagrams-wasm, the WebAssembly build of @moonrockz/diagrams, and the runtimes that it needs.
order: 3
---
# JavaScript with WebAssembly

The npm package `@moonrockz/diagrams-wasm` is the diagrams.mbt library compiled to
WebAssembly with garbage collection. It has the functions, the TypeScript types and the
results of [`@moonrockz/diagrams`](getting-started.md), and the same version. Only the
compiled module is different.

## Which package to use

| | `@moonrockz/diagrams` | `@moonrockz/diagrams-wasm` |
| --- | --- | --- |
| Compiled to | JavaScript | WebAssembly in a JavaScript module |
| Node.js | 20 or later | 24 or later |
| Browsers | Each browser with ES modules | Chromium 156 and Firefox 157 are tested |
| Packed size | about 1.2 MB | about 0.9 MB |
| First result | slower | faster: 124 ms against 156 ms in Node.js, 98 ms against 256 ms in Chromium |
| Each operation | the reference | 0.40 to 0.80 of the time of JavaScript |

Use `@moonrockz/diagrams-wasm` when each of your runtimes has the WebAssembly features
below. Use `@moonrockz/diagrams` when a runtime is older or not tested, such as Node.js
20 or 22, or Safari. `apps/npm/MEASUREMENTS.md` in the repository has the measurements.

## Install and import

```shell
npm install @moonrockz/diagrams-wasm
```

The import paths have the same form as the JavaScript package:

| Import | Contents |
| --- | --- |
| `@moonrockz/diagrams-wasm` | `version`, `libraryVersion` and `DiagramsInputError` |
| `@moonrockz/diagrams-wasm/mermaid` | The Mermaid operations, their types and the diagnostic code lists |

<!-- example: wasm-render.ts -->
```ts
import { renderSvg } from "@moonrockz/diagrams-wasm/mermaid";

// The import completes when the WebAssembly module is ready, so the call is synchronous.
const result = renderSvg(`stateDiagram-v2
  [*] --> Idle
  Idle --> Busy : start
`);

if (result.output !== undefined) {
  console.log(result.output.slice(0, 4)); // <svg
}
```

The package embeds its WebAssembly module, so it needs no file system access, no
`fetch` and no bundler configuration. The import compiles the module: an `import`
completes when the module is ready, and each function is synchronous, as in the
JavaScript package. The [quick start](getting-started.md) and the
[value contract](values.md) apply to both packages.

## Runtime requirements

The module needs three features of the runtime:

- WebAssembly garbage collection.
- The JS String Builtins of WebAssembly.
- The imported string constants of WebAssembly.

On a runtime that does not have one of them, the import fails with an error that names
the feature and the JavaScript package:

| Runtime | Error of the import |
| --- | --- |
| Node.js 20 | `@moonrockz/diagrams-wasm/mermaid needs WebAssembly garbage collection, which this runtime does not have. Use @moonrockz/diagrams/mermaid on this runtime.` |
| Node.js 22 | `@moonrockz/diagrams-wasm/mermaid needs the imported string constants of WebAssembly, which this runtime does not have. Use @moonrockz/diagrams/mermaid on this runtime.` |

The `engines` field of the package is `node >=24`, so npm also gives a warning when a
project on an older Node.js installs it.

## Use one package

Each package has its own runtime and so its own `DiagramsInputError` class. An error of
one package is not an `instanceof` the class of the other package. Use one of the two
packages in a program. To change from one package to the other, change the dependency
and the import paths; the code that calls the functions does not change.
