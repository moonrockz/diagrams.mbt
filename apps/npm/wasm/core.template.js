// Written by mise run npm:build from apps/npm/wasm/core.template.js and the wasm-gc module
// of the entry package. Do not edit.
//
// The WebAssembly core of an entry point of @moonrockz/diagrams-wasm (openspec change
// add-npm-wasm-entry, designs LOAD-1, STR-1 and RT-1). It has the functions of the JavaScript core, with the same
// names: each takes JSON text and gives JSON text. The import of this module completes
// when the WebAssembly instance is ready, so each function is synchronous. MODULE is the
// base64 text of the gzip of the module.

const MODULE = "__MODULE__";

const ENTRY = "__ENTRY__";

// A module with one struct type. It is valid only with WebAssembly garbage collection.
const GC_PROBE = new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0, 1, 5, 1, 95, 1, 127, 0]);

function unsupported(feature) {
  return new Error(
    `@moonrockz/diagrams-wasm/${ENTRY} needs ${feature}, which this runtime does not have. ` +
      `Use @moonrockz/diagrams/${ENTRY} on this runtime.`,
  );
}

function decode(text) {
  if (typeof Uint8Array.fromBase64 === "function") return Uint8Array.fromBase64(text);
  const binary = atob(text);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

if (typeof WebAssembly !== "object" || !WebAssembly.validate(GC_PROBE)) {
  throw unsupported("WebAssembly garbage collection");
}

// The module uses the JS String Builtins of WebAssembly for each string, and imports its
// string constants from the module "_". A runtime that does not have one of them leaves
// its functions or constants as imports. Node.js 22 has the builtins but not the imported
// string constants, and its compiler crashes on this module after some calls, so the
// constants are also a requirement (measurements in apps/npm/MEASUREMENTS.md).
const packed = new Blob([decode(MODULE)]).stream().pipeThrough(new DecompressionStream("gzip"));
const module = await WebAssembly.compile(new Uint8Array(await new Response(packed).arrayBuffer()), {
  builtins: ["js-string"],
  importedStringConstants: "_",
});
const left = new Set(WebAssembly.Module.imports(module).map((item) => item.module));
if (left.has("wasm:js-string")) throw unsupported("the JS String Builtins of WebAssembly");
if (left.has("_")) throw unsupported("the imported string constants of WebAssembly");
const instance = await WebAssembly.instantiate(module, {
  console: { log: (text) => console.log(text) },
});

export const { __EXPORTS__ } = instance.exports;
