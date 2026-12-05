// The scenarios of the fresh consumer test (design TEST-1). The test copies this file
// into an empty project that installed the packed tarball, so the imports resolve to
// the installed package. Run with each supported Node.js version.

import assert from "node:assert/strict";

import { libraryVersion, version } from "@moonrockz/diagrams";
import {
  DiagramsInputError,
  printDiagram,
  readDiagram,
  renderSvg,
  stateDiagnosticCodes,
  toState,
} from "@moonrockz/diagrams/mermaid";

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

console.log(`fresh consumer: Node.js ${process.versions.node}, package ${version}, library ${libraryVersion}`);
