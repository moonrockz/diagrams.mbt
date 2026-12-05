// Runtime measurements, deliberately separate from timing-sensitive pass/fail tests.
// Run with `mise run measure:projection`. Both builds come from the same facade.
import assert from "node:assert/strict";
import { cpus, platform, arch } from "node:os";

function fixture(n) {
  let source = "flowchart LR\n";
  for (let i = 0; i < n; i++) source += ` N${i}[Node ${i}]\n`;
  return source;
}
function median(fn) {
  for (let i = 0; i < 3; i++) fn();
  const samples = [];
  for (let i = 0; i < 9; i++) {
    const start = performance.now();
    fn();
    samples.push(performance.now() - start);
  }
  return samples.sort((a, b) => a - b)[4];
}
console.log(`Node ${process.version}; ${platform()} ${arch()}; ${cpus()[0].model}`);
console.log("Medians of 9 runs after 3 warmups; milliseconds. Independent nodes; no edges.");
console.log("| Build | Nodes | Open/close ms | Per-event ms | Batch-256 ms | Host JSON ms | Projection/SVG ms | Events | JSON bytes | SVG bytes | Heap delta bytes |\n| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |");
const expected = new Map();
for (const entry of ["mermaid", "mermaid-wasm"]) {
  const api = await import(`../package/${entry}.js`);
  for (const n of [10, 500]) {
    const source = fixture(n);
    function open() {
      const result = api.openFlowchartTraversal(source);
      assert.equal(result.error, undefined);
      return result.session;
    }
    function drain(session, batched) {
      const observations = [];
      try {
        for (;;) {
          const step = batched ? api.nextTraversalBatch(session) : api.nextTraversal(session);
          if (batched) observations.push(...step.observations);
          else if (step.observation) observations.push(step.observation);
          if (step.outcome !== "Running") {
            assert.equal(step.outcome, "Completed");
            return observations;
          }
        }
      } finally { api.closeTraversal(session); }
    }
    const openMs = median(() => api.closeTraversal(open()));
    // Isolate boundary + traversal from parsing/index construction.
    function traversalTime(batched) {
      const sessions = Array.from({ length: 12 }, open);
      let i = 0;
      return median(() => drain(sessions[i++], batched));
    }
    const perEventMs = traversalTime(false);
    const batchMs = traversalTime(true);
    const observations = drain(open(), true);
    assert.deepEqual(observations, drain(open(), false));
    const bytes = Buffer.byteLength(JSON.stringify(observations));
    const jsonMs = median(() => JSON.parse(JSON.stringify(observations)));
    const projectionMs = median(() => {
      const result = api.renderFlowchartProjection(source, { overrides: [{ index: 0, status: "Failed" }] });
      assert.ok(result.output);
    });
    const svg = api.renderFlowchartProjection(source, { overrides: [{ index: 0, status: "Failed" }] }).output;
    const svgBytes = Buffer.byteLength(svg);
    if (entry === "mermaid") expected.set(n, { observations, svg });
    else assert.deepEqual({ observations, svg }, expected.get(n));
    // Warm both paths before measuring retained heap after explicit disposal.
    function disposeCycle() {
      const session = open();
      api.nextTraversalBatch(session, { count: 8 });
      assert.equal(api.closeTraversal(session), true);
    }
    for (let i = 0; i < 20; i++) disposeCycle();
    global.gc();
    const before = process.memoryUsage().heapUsed;
    for (let i = 0; i < 200; i++) disposeCycle();
    global.gc();
    const heapDelta = process.memoryUsage().heapUsed - before;
    console.log(`| ${entry} | ${n} | ${openMs.toFixed(3)} | ${perEventMs.toFixed(3)} | ${batchMs.toFixed(3)} | ${jsonMs.toFixed(3)} | ${projectionMs.toFixed(3)} | ${observations.length} | ${bytes} | ${svgBytes} | ${heapDelta} |`);
  }
}
console.log("Heap delta is an observational V8 heap measurement, including Wasm-GC objects; it is not RSS or a leak bound. Projection includes parse, logical projection, layout, SVG and serialization. Traversal includes payload serialization and host array collection. Host JSON is stringify/parse of the collected observations, not isolated generated-codec time. Batching cannot prune within a returned batch.");
