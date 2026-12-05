# @moonrockz/diagrams-wasm

Read, edit, print, convert and render Mermaid diagrams in JavaScript and
TypeScript with WebAssembly. The package is the
[diagrams.mbt](https://github.com/moonrockz/diagrams.mbt) MoonBit library compiled to
WebAssembly with garbage collection. It has the functions, the types and the results of
[`@moonrockz/diagrams`](https://www.npmjs.com/package/@moonrockz/diagrams), the same
library compiled to JavaScript, and the same version. It needs no browser and no DOM, and
it has no dependencies.

> **Experimental (0.x).** The API can change in any minor release.

## Install

```shell
npm install @moonrockz/diagrams-wasm
```

The package is ES modules only. TypeScript types are included. It needs a runtime with
WebAssembly garbage collection, the JS String Builtins and the imported string
constants of WebAssembly: Node.js 24 or later, or a current browser. Chromium 156 and
Firefox 157 are tested; Safari is not. On another runtime the import fails with an error
that names the missing feature, for example on Node.js 22:

```text
@moonrockz/diagrams-wasm/mermaid needs the imported string constants of WebAssembly,
which this runtime does not have. Use @moonrockz/diagrams/mermaid on this runtime.
```

Use `@moonrockz/diagrams` on such a runtime.

## Render a diagram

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

## Imports

| Import | Contents |
| --- | --- |
| `@moonrockz/diagrams-wasm` | `version`, the package version; `libraryVersion`, the version of diagrams.mbt that it is compiled from; and `DiagramsInputError` |
| `@moonrockz/diagrams-wasm/mermaid` | The Mermaid operations, their types and the diagnostic code lists |

The functions, the options and the values are those of
[`@moonrockz/diagrams`](https://www.npmjs.com/package/@moonrockz/diagrams), whose README
documents them, and of the
[JavaScript docs](https://github.com/moonrockz/diagrams.mbt/blob/main/docs/npm/webassembly.md).
The import compiles the embedded module, so each function is synchronous.

Use one of the two packages in a program: each has its own `DiagramsInputError` class,
so an error of one package is not an `instanceof` the class of the other.

## License

Apache-2.0. The compiled module contains code and data of other projects; `NOTICE`
lists them with their license files.
