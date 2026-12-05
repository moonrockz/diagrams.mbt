// The scenarios of the fresh consumer test (design TEST-1 of publish-npm-package and
// TEST-2 of add-npm-wasm-entry). The test copies this file into an empty project that
// installed one packed tarball, so the imports resolve to the installed package. Usage:
// node scenarios.mjs [package name], with `@moonrockz/diagrams` (the default) or
// `@moonrockz/diagrams-wasm`. Run with each supported Node.js version.

import assert from "node:assert/strict";

const name = process.argv[2] ?? "@moonrockz/diagrams";
const { libraryVersion, version } = await import(name);
const {
  DiagramsInputError,
  printDiagram,
  readDiagram,
  renderSvg,
  stateDiagnosticCodes,
  toState,
} = await import(`${name}/mermaid`);

assert.match(version, /^\d+\.\d+\.\d+$/);
assert.match(libraryVersion, /^\d+\.\d+\.\d+$/);

const source = "stateDiagram-v2\n    [*] --> Idle\n    Idle --> Busy : start\n    Busy --> [*]\n";
const read = readDiagram(source);
assert.deepStrictEqual(read.diagnostics, []);
assert.equal(read.ast.kind, "State");

const statements = read.ast.value.statements.map((statement) =>
  statement.kind.kind === "Transition" && statement.kind.label === "start"
    ? { ...statement, kind: { ...statement.kind, label: "begin" } }
    : statement,
);
const changed = JSON.parse(JSON.stringify({ ...read.ast.value, statements }));
const printed = printDiagram({ kind: "State", value: changed });
assert.match(printed.output, /Idle --> Busy : begin/);
assert.equal(toState(changed, { id: "chart" }).state.id, "chart");

const rendered = renderSvg(printed.output, { mode: { kind: "Fixed", value: "Dark" } });
assert.equal(rendered.mediaType, "image/svg+xml");
assert.match(rendered.output, /^<svg/);

const broken = readDiagram("stateDiagram-v2\n    A --> \n");
assert.ok(broken.diagnostics.every((d) => stateDiagnosticCodes.includes(d.code)));

assert.throws(
  () => readDiagram(source, { stateLimits: { states: 1.5 } }),
  (error) => error instanceof DiagramsInputError && error.path === "options.stateLimits.states",
);

// Many calls of each operation, so a runtime that fails after some calls, as the
// optimizing compiler of Node.js 22 does on the WebAssembly module, fails the test.
const calls = 500;
for (let i = 0; i < calls; i++) {
  const text = `stateDiagram-v2\n    [*] --> S${i}\n    S${i} --> Done : step ${i}\n`;
  const each = readDiagram(text);
  assert.deepStrictEqual(each.diagnostics, []);
  assert.match(printDiagram(each.ast).output, new RegExp(`step ${i}`));
  assert.equal(toState(each.ast.value).diagnostics.length, 0);
  if (i % 50 === 0) assert.match(renderSvg(text).output, /^<svg/);
}

console.log(
  `fresh consumer: ${name} ${version}, library ${libraryVersion}, Node.js ${process.versions.node}, ${calls} calls of each operation`,
);
