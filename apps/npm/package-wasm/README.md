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

The package is ES modules only and needs Node.js 24 or later, or a browser with
WebAssembly garbage collection and the JS String Builtins of WebAssembly, such as
current Chromium and Firefox. On an older runtime the import fails with an error that
names the missing feature; use `@moonrockz/diagrams` there. TypeScript types are
included.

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

The entry point `@moonrockz/diagrams-wasm/mermaid` has the functions of
`@moonrockz/diagrams/mermaid`; its README documents them. Use one of the two packages in
a program: each has its own `DiagramsInputError` class.

## License

Apache-2.0. The compiled module contains code and data of other projects; `NOTICE`
lists them with their license files.
