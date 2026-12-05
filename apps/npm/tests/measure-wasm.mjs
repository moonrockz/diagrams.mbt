// The measurements of design MEAS-1 (openspec change add-npm-wasm-entry) in Node.js: the
// size of each module, the time from the start of a process to the first result, and
// the median time of each operation, for the JavaScript entry point and the WebAssembly
// entry point. Run `mise run npm:build`, then `node apps/npm/tests/measure-wasm.mjs`
// with the Node.js version to measure. The results are in apps/npm/MEASUREMENTS.md.

import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { gzipSync } from "node:zlib";

const packageDir = new URL("../package/", import.meta.url);
const wasmFile = new URL(
  "../../../_build/npm/mermaid.wasm",
  import.meta.url,
);
const runs = 10;

function chain(n) {
  let source = "stateDiagram-v2\n    [*] --> S0\n";
  for (let i = 0; i < n; i++) source += `    S${i} --> S${i + 1} : step ${i}\n`;
  return source;
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[Math.floor(sorted.length / 2)];
}

function time(fn) {
  for (let i = 0; i < 3; i++) fn();
  const samples = [];
  const deadline = performance.now() + 2000;
  while (samples.length < 5 || (performance.now() < deadline && samples.length < 1000)) {
    const start = performance.now();
    fn();
    samples.push(performance.now() - start);
  }
  return median(samples);
}

const ms = (value) => `${value.toFixed(2)} ms`;

console.log(`Node.js ${process.version}\n`);

// Sizes.
console.log("| File | Bytes | After gzip -9 |\n| --- | --- | --- |");
for (const [label, url] of [
  ["mermaid.core.js", new URL("mermaid.core.js", packageDir)],
  ["mermaid.wasm", wasmFile],
  ["package-wasm/mermaid.core.js (gzip as base64)", new URL("../package-wasm/mermaid.core.js", packageDir)],
]) {
  const bytes = readFileSync(url);
  console.log(`| ${label} | ${bytes.length} | ${gzipSync(bytes, { level: 9 }).length} |`);
}

// The time from the start of a new process to the first result of renderSvg.
const source = "stateDiagram-v2\n  [*] --> A\n  A --> B : go\n";
const children = {
  "JavaScript entry point": `
    const start = performance.now();
    const m = await import(${JSON.stringify(new URL("mermaid.js", packageDir).href)});
    m.renderSvg(${JSON.stringify(source)});
    console.log(performance.now() - start);`,
  "WebAssembly entry point (embedded gzip as base64)": `
    const start = performance.now();
    const m = await import(${JSON.stringify(new URL("../package-wasm/mermaid.js", packageDir).href)});
    m.renderSvg(${JSON.stringify(source)});
    console.log(performance.now() - start);`,
  "WebAssembly module from a separate file (fs)": `
    const start = performance.now();
    const { readFile } = await import("node:fs/promises");
    const module = await WebAssembly.compile(await readFile(${JSON.stringify(fileURLToPath(wasmFile))}), {
      builtins: ["js-string"], importedStringConstants: "_" });
    const constants = {};
    for (const item of WebAssembly.Module.imports(module)) if (item.module === "_") constants[item.name] = item.name;
    const instance = await WebAssembly.instantiate(module, { _: constants, console: { log: console.log } });
    instance.exports.renderSvg(${JSON.stringify(source)}, "{}");
    console.log(performance.now() - start);`,
};
console.log(`\n| Time from process start to the first result (median of ${runs}) | Time |\n| --- | --- |`);
for (const [label, code] of Object.entries(children)) {
  const samples = [];
  for (let i = 0; i < runs; i++) {
    const out = execFileSync(process.execPath, ["--input-type=module", "-e", code], { encoding: "utf8" });
    samples.push(Number(out.trim().split("\n").at(-1)));
  }
  console.log(`| ${label} | ${ms(median(samples))} |`);
}

// The median time of each operation.
const js = await import(new URL("mermaid.js", packageDir).href);
const wasm = await import(new URL("../package-wasm/mermaid.js", packageDir).href);
const sources = {
  "corpus docs/020.mmd (largest state fixture)": readFileSync(
    new URL("../../../tests/corpus/mermaid-states/docs/020.mmd", import.meta.url),
    "utf8",
  ),
  "chain of 1000 transitions": chain(1000),
};
console.log("\n| Source | Operation | JavaScript | WebAssembly | WebAssembly / JavaScript |\n| --- | --- | --- | --- | --- |");
for (const [label, text] of Object.entries(sources)) {
  const ast = js.readDiagram(text).ast;
  const operations = {
    readDiagram: (m) => m.readDiagram(text),
    printDiagram: (m) => m.printDiagram(ast),
    toState: (m) => m.toState(ast.value),
    renderSvg: (m) => m.renderSvg(text),
  };
  for (const [name, op] of Object.entries(operations)) {
    const a = time(() => op(js));
    const b = time(() => op(wasm));
    console.log(`| ${label} | ${name} | ${ms(a)} | ${ms(b)} | ${(b / a).toFixed(2)} |`);
  }
}
