import { renderSvg } from "@moonrockz/diagrams-wasm/mermaid";

// The import completes when the WebAssembly module is ready, so the call is synchronous.
const result = renderSvg(`stateDiagram-v2
  [*] --> Idle
  Idle --> Busy : start
`);

if (result.output !== undefined) {
  console.log(result.output.slice(0, 4)); // <svg
}
