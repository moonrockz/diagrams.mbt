// The JavaScript side of the JSON step of design DATA-3: the time of an operation of the
// MoonBit module against JSON.parse of its result and the input check and
// JSON.stringify of the wrapper. Run `mise run npm:build`, then
// `node apps/npm/tests/measure.mjs`. The results are in apps/npm/MEASUREMENTS.md.

import { readFileSync } from "node:fs";
import { performance } from "node:perf_hooks";

import * as core from "../package/mermaid.core.js";
import { structured } from "../package/runtime.js";

function chain(n) {
  let source = "stateDiagram-v2\n    [*] --> S0\n";
  for (let i = 0; i < n; i++) source += `    S${i} --> S${i + 1} : step ${i}\n`;
  return source;
}

function time(fn) {
  for (let i = 0; i < 3; i++) fn();
  const runs = [];
  const deadline = performance.now() + 2000;
  while (runs.length < 5 || (performance.now() < deadline && runs.length < 1000)) {
    const start = performance.now();
    fn();
    runs.push(performance.now() - start);
  }
  runs.sort((a, b) => a - b);
  return runs[Math.floor(runs.length / 2)];
}

const sources = {
  "corpus docs/020.mmd": readFileSync(new URL("../../../tests/corpus/mermaid-states/docs/020.mmd", import.meta.url), "utf8"),
  "chain of 1000 transitions": chain(1000),
};

for (const [label, source] of Object.entries(sources)) {
  const text = core.readDiagram(source, "{}");
  const tree = JSON.parse(text).ok.ast;
  const treeText = JSON.stringify(tree);
  const read = time(() => core.readDiagram(source, "{}"));
  const parse = time(() => JSON.parse(text));
  const check = time(() => structured(tree, "parsedDiagram"));
  const print = time(() => core.printDiagram(treeText, "{}"));
  console.log(
    `${label} (${source.length} chars, result ${text.length} chars): ` +
      `readDiagram core ${read.toFixed(3)} ms, JSON.parse ${parse.toFixed(3)} ms, ` +
      `check and stringify of the tree ${check.toFixed(3)} ms, printDiagram core ${print.toFixed(3)} ms`,
  );
}
