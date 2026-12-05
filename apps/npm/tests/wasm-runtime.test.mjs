// The error of design RT-1 (openspec change add-npm-wasm-entry): on a runtime without
// WebAssembly garbage collection, the JS String Builtins or the imported string constants,
// the import of `@moonrockz/diagrams-wasm/mermaid` fails with an error that names the
// missing feature and the JavaScript package. Each case runs in a new Node.js process
// that removes the feature before the import. The tests run when DIAGRAMS_NPM_PACKAGE is
// `package-wasm`.

import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { describe, test } from "node:test";

const packageDir = process.env.DIAGRAMS_NPM_PACKAGE ?? "package";
const wrapper = new URL("../package-wasm/mermaid.js", import.meta.url).href;
const javascript = new URL("../package/mermaid.js", import.meta.url).href;

// Run `setup`, then import the entry point in a new process; give its exit status and its
// standard error.
function importAfter(setup) {
  const code = `${setup}\nawait import(${JSON.stringify(wrapper)});\n`;
  return spawnSync(process.execPath, ["--input-type=module", "-e", code], { encoding: "utf8" });
}

// Compile with the options of the entry point except those that `remove` names.
function compileWithout(...remove) {
  return `const compile = WebAssembly.compile;
WebAssembly.compile = (bytes, options = {}) => {
  const rest = { ...options };
  for (const name of ${JSON.stringify(remove)}) delete rest[name];
  return compile(bytes, rest);
};`;
}

function message(feature) {
  return (
    `@moonrockz/diagrams-wasm/mermaid needs ${feature}, which this runtime does not have. ` +
    "Use @moonrockz/diagrams/mermaid on this runtime."
  );
}

describe("the runtime error of the WebAssembly package", { skip: packageDir !== "package-wasm" && "not the WebAssembly package" }, () => {
  test("the import succeeds when the runtime has each feature", () => {
    const result = importAfter("");
    assert.equal(result.status, 0, result.stderr);
  });

  test("without WebAssembly garbage collection", () => {
    const result = importAfter("WebAssembly.validate = () => false;");
    assert.notEqual(result.status, 0);
    assert.ok(result.stderr.includes(message("WebAssembly garbage collection")), result.stderr);
  });

  test("without the JS String Builtins", () => {
    const result = importAfter(compileWithout("builtins", "importedStringConstants"));
    assert.notEqual(result.status, 0);
    assert.ok(result.stderr.includes(message("the JS String Builtins of WebAssembly")), result.stderr);
  });

  test("without the imported string constants", () => {
    const result = importAfter(compileWithout("importedStringConstants"));
    assert.notEqual(result.status, 0);
    assert.ok(result.stderr.includes(message("the imported string constants of WebAssembly")), result.stderr);
  });

  test("the JavaScript package works where the WebAssembly package fails", () => {
    const code = `WebAssembly.validate = () => false;
const m = await import(${JSON.stringify(javascript)});
if (!m.renderSvg("stateDiagram-v2\\n  [*] --> A\\n").output?.startsWith("<svg")) process.exit(3);`;
    const result = spawnSync(process.execPath, ["--input-type=module", "-e", code], { encoding: "utf8" });
    assert.equal(result.status, 0, result.stderr);
  });
});
