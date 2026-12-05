// The runtime error of the fresh consumer test (design RT-1 of add-npm-wasm-entry). The
// test copies this file into an empty project that installed the WebAssembly package
// and runs it on a Node.js version that the package does not support. Usage:
// node runtime-error.mjs <the missing feature that the error names>.

import assert from "node:assert/strict";

const feature = process.argv[2];
assert.ok(feature, "usage: node runtime-error.mjs <feature>");
let error;
try {
  await import("@moonrockz/diagrams-wasm/mermaid");
} catch (caught) {
  error = caught;
}
assert.ok(error, `the import succeeded on Node.js ${process.versions.node}`);
assert.equal(
  error.message,
  `@moonrockz/diagrams-wasm/mermaid needs ${feature}, which this runtime does not have. ` +
    "Use @moonrockz/diagrams/mermaid on this runtime.",
);
console.log(`runtime error: Node.js ${process.versions.node}: ${error.message}`);
