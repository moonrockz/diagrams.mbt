// The Node.js tests of the entry point `@moonrockz/diagrams/mermaid`. Run them with
// `mise run test:npm`, which builds the package and writes the oracle results first.

import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { describe, test } from "node:test";

import {
  DiagramsInputError,
  printDiagram,
  readDiagram,
  renderSvg,
  toState,
} from "../package/mermaid.js";

const oracle = process.env.DIAGRAMS_NPM_ORACLE;

describe("parity with the native library", { skip: !oracle && "no oracle" }, () => {
  const names = oracle ? readdirSync(oracle).filter((name) => name.endsWith(".json")).sort() : [];

  test("the oracle has each fixture", () => {
    assert.ok(names.length >= 55, `${names.length} oracle files`);
    assert.ok(names.includes("state-non-bmp.json"));
    assert.ok(names.includes("state-malformed.json"));
  });

  for (const name of names) {
    test(name, () => {
      const expected = JSON.parse(readFileSync(join(oracle, name), "utf8"));
      const read = readDiagram(expected.source);
      assert.deepStrictEqual(read, expected.read);
      if (read.ast !== undefined) {
        assert.deepStrictEqual(printDiagram(read.ast), expected.print);
      }
      if (read.ast?.kind === "State") {
        assert.deepStrictEqual(toState(read.ast.value), expected.toState);
      }
      assert.deepStrictEqual(renderSvg(expected.source), expected.render);
    });
  }
});

describe("a state diagram through the package", () => {
  const source = "stateDiagram-v2\n    [*] --> Idle\n    Idle --> Busy : start\n    Busy --> [*]\n";

  test("reads, changes, prints, converts and renders", () => {
    const read = readDiagram(source);
    assert.deepStrictEqual(read.diagnostics, []);
    assert.equal(read.ast.kind, "State");
    const diagram = read.ast.value;
    const statements = diagram.statements.map((statement) =>
      statement.kind.kind === "Transition" && statement.kind.label === "start"
        ? { ...statement, kind: { ...statement.kind, label: "begin" } }
        : statement,
    );
    const changed = { ...diagram, statements };

    const printed = printDiagram({ kind: "State", value: changed });
    assert.deepStrictEqual(printed.diagnostics, []);
    assert.match(printed.output, /Idle --> Busy : begin/);

    const conversion = toState(changed, { id: "chart" });
    assert.equal(conversion.state.id, "chart");
    const labels = conversion.state.transitions.map((transition) => transition.label);
    assert.ok(labels.includes("begin"), JSON.stringify(labels));

    const rendered = renderSvg(printed.output);
    assert.equal(rendered.mediaType, "image/svg+xml");
    assert.match(rendered.output, /^<svg/);
    assert.match(rendered.output, /begin/);
  });

  test("an absent options object is the default options", () => {
    assert.deepStrictEqual(readDiagram(source), readDiagram(source, {}));
    assert.deepStrictEqual(renderSvg(source), renderSvg(source, { mode: { kind: "Adaptive" } }));
  });

  test("a partial limits object keeps the other defaults", () => {
    const limited = readDiagram(source, { stateLimits: { transitions: 1 } });
    assert.ok(limited.diagnostics.length > 0);
    assert.deepStrictEqual(readDiagram(source, { stateLimits: {} }), readDiagram(source));
  });

  test("positions are UTF-16 offsets", () => {
    const text = "stateDiagram-v2\n    A : 😀\n    A --> \n";
    const { diagnostics } = readDiagram(text);
    const error = diagnostics.find((d) => d.severity === "Error");
    assert.equal(error.span.start.offset, text.indexOf("    A --> "));
  });
});

describe("input errors", () => {
  const source = "stateDiagram-v2\n    [*] --> A\n";

  function refusal(call) {
    try {
      call();
    } catch (error) {
      assert.ok(error instanceof DiagramsInputError);
      assert.ok(error instanceof TypeError);
      assert.equal(error.message, `${error.path}: expected ${error.expected}`);
      return `${error.path}: ${error.expected}`;
    }
    assert.fail("no error");
  }

  test("an unknown kind names the statement and the permitted alternatives", () => {
    const { ast } = readDiagram(source);
    const statements = [{ ...ast.value.statements[0], kind: { kind: "Gantt" } }];
    assert.equal(
      refusal(() => printDiagram({ kind: "State", value: { ...ast.value, statements } })),
      'parsedDiagram.value.statements[0].kind.kind: one of "State", "Composite", "EndComposite", "Concurrent", "Transition", "Description", "Note", "FloatingNote", "Direction", "AccTitle", "AccDescription", "Presentation", "Comment", "Invalid"',
    );
  });

  test("each kind of incorrect value names its path", () => {
    assert.equal(refusal(() => readDiagram(42)), "source: a string");
    assert.equal(
      refusal(() => readDiagram(source, { stateLimits: { states: 1.5 } })),
      "options.stateLimits.states: an integer in the 32-bit signed range",
    );
    assert.equal(
      refusal(() => readDiagram(source, { stateLimits: { states: Number.NaN } })),
      "options.stateLimits.states: a finite number",
    );
    assert.equal(
      refusal(() => readDiagram(source, { stateLimits: new Map() })),
      "options.stateLimits: a plain object",
    );
    assert.equal(
      refusal(() => readDiagram(source, { stateLimit: {} })),
      'options.stateLimit: one of the properties "limits", "zenumlLimits", "architectureLimits", "stateLimits"',
    );
    assert.equal(
      refusal(() => renderSvg(source, { idPrefix: () => "x" })),
      "options.idPrefix: plain data",
    );
    const cycle = {};
    cycle.self = cycle;
    assert.equal(refusal(() => renderSvg(source, cycle)), "options.self: plain data without a cycle");
  });

  test("a call after an input error gives the correct result", () => {
    const expected = readDiagram(source);
    refusal(() => printDiagram({ kind: "Gantt" }));
    assert.deepStrictEqual(readDiagram(source), expected);
  });

  test("a property with the value undefined is absent", () => {
    assert.deepStrictEqual(readDiagram(source, { stateLimits: undefined }), readDiagram(source));
  });
});
