// The Node.js tests of the entry points `@moonrockz/diagrams/mermaid` and
// `@moonrockz/diagrams-wasm/mermaid`. Run them with `mise run test:npm`, which builds the
// packages, writes the oracle results first and runs the tests once for each package.
// DIAGRAMS_NPM_PACKAGE names the package directory under apps/npm: `package` (the
// default) or `package-wasm`.

import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { describe, test } from "node:test";

const packageDir = process.env.DIAGRAMS_NPM_PACKAGE ?? "package";
const mermaid = await import(`../${packageDir}/mermaid.js`);
const {
  DiagramsInputError,
  print,
  printDiagram,
  read: readSequence,
  readDiagram,
  renderSvg,
  toArchitecture,
  toFlowchart,
  toSequence,
  toState,
  toSwimlane,
  toZenumlSequence,
} = mermaid;

const oracle = process.env.DIAGRAMS_NPM_ORACLE;

describe("parity with the native library", { skip: !oracle && "no oracle" }, () => {
  const names = oracle ? readdirSync(oracle).filter((name) => name.endsWith(".json")).sort() : [];
  const converters = { toState, toFlowchart, toSequence, toSwimlane, toZenumlSequence, toArchitecture };

  test("the oracle has each fixture", () => {
    assert.ok(names.length >= 324, `${names.length} oracle files`);
    assert.ok(names.includes("apps_npm_tests_fixtures_state-non-bmp.json"));
    assert.ok(names.includes("apps_npm_tests_fixtures_state-malformed.json"));
  });

  test("the fixtures cover each family", () => {
    const families = new Set();
    for (const name of names) {
      const expected = JSON.parse(readFileSync(join(oracle, name), "utf8"));
      if (expected.read.ast) families.add(expected.read.ast.kind);
    }
    assert.deepStrictEqual([...families].sort(), [
      "Architecture",
      "Flowchart",
      "Sequence",
      "State",
      "Swimlane",
      "Zenuml",
    ]);
  });

  for (const name of names) {
    test(name, () => {
      const expected = JSON.parse(readFileSync(join(oracle, name), "utf8"), (key, value) =>
        value !== null && typeof value === "object" && Object.keys(value).length === 1 && typeof value.$nonFinite === "string"
          ? Number(value.$nonFinite)
          : value,
      );
      const read = readDiagram(expected.source);
      assert.deepStrictEqual(read, expected.read);
      if (read.ast !== undefined) {
        assert.deepStrictEqual(printDiagram(read.ast), expected.print);
        const { operation, result } = expected.convert;
        assert.deepStrictEqual(converters[operation](read.ast.value), result);
      }
      if (expected.sequence !== null) {
        assert.deepStrictEqual(read.ast.kind, "Sequence");
        assert.deepStrictEqual(readSequence(expected.source), expected.sequence.read);
        assert.equal(print(read.ast.value), expected.sequence.print);
      }
      assert.deepStrictEqual(renderSvg(expected.source), expected.render);
      assert.deepStrictEqual(
        renderSvg(expected.source, { mode: { kind: "Fixed", value: "Dark" } }),
        expected.renderDark,
      );
      assert.deepStrictEqual(
        renderSvg(expected.source, { mode: { kind: "Fixed", value: "Light" }, idPrefix: "doc-" }),
        expected.renderLight,
      );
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

test("journeyLimits accepts the exact task count and rejects an extra task", () => {
  const source = "journey\n    section Intake\n      Track: 4: Maintainer\n      Review: 3: Maintainer, Engineer\n";
  const read = readDiagram(source, { journeyLimits: { tasks: 2 } });
  assert.deepStrictEqual(read.diagnostics, []);
  assert.equal(read.ast.kind, "Journey");
  const { journey, diagnostics } = mermaid.toJourney(read.ast.value);
  assert.deepStrictEqual(diagnostics, []);
  assert.deepStrictEqual(journey.sections[0].tasks[1].actors, ["Maintainer", "Engineer"]);

  const limited = readDiagram(source, { journeyLimits: { tasks: 1 } });
  assert.equal(limited.diagnostics[0].code, "journey/task-limit");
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
      "options.stateLimits.states: an integer in the 32-bit signed range",
    );
    assert.equal(
      refusal(() => readDiagram(source, { stateLimits: new Map() })),
      "options.stateLimits: a plain object",
    );
    assert.equal(
      refusal(() => readDiagram(source, { stateLimit: {} })),
      'options.stateLimit: one of the properties "limits", "zenumlLimits", "architectureLimits", "stateLimits", "agentflowLimits", "erLimits", "journeyLimits", "requirementLimits", "gitgraphLimits", "c4Limits"',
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

describe("limits and validation for each family", () => {
  const families = [
    {
      family: "State",
      source: "stateDiagram-v2\n    [*] --> A\n    A --> B\n    B --> C\n",
      option: "stateLimits",
      limit: { transitions: 1 },
      convert: toState,
      statementKind: "Transition",
    },
    {
      family: "Flowchart",
      source: "flowchart LR\n    A --> B\n    B --> C\n    C --> D\n",
      option: "limits",
      limit: { edges: 1 },
      convert: toFlowchart,
    },
    {
      family: "Swimlane",
      source: "swimlane-beta LR\n  subgraph Sales\n    a[A]\n    b[B]\n  end\n  subgraph Ops\n    c[C]\n  end\n  a --> b --> c\n",
      option: "limits",
      limit: { edges: 1 },
      convert: toSwimlane,
    },
    {
      family: "Zenuml",
      source: "zenuml\nA.start() {\n  B.go()\n  C.go()\n  D.go()\n}\n",
      option: "zenumlLimits",
      limit: { events: 1 },
      convert: toZenumlSequence,
    },
    {
      family: "Architecture",
      source: "architecture-beta\n    service a(server)[A]\n    service b(server)[B]\n    service c(server)[C]\n    a:R --> L:b\n    b:R --> L:c\n",
      option: "architectureLimits",
      limit: { edges: 1 },
      convert: toArchitecture,
    },
    {
      family: "Sequence",
      source: "sequenceDiagram\n    A->>B: hello\n    B-->>A: hi\n",
      convert: toSequence,
    },
  ];

  function refusal(call) {
    try {
      call();
    } catch (error) {
      assert.ok(error instanceof DiagramsInputError, String(error));
      return `${error.path}: ${error.expected}`;
    }
    assert.fail("no error");
  }

  for (const { family, source, option, limit, convert } of families) {
    describe(family, () => {
      const read = readDiagram(source);

      test("reads without diagnostics and converts", () => {
        assert.deepStrictEqual(read.diagnostics, [], JSON.stringify(read.diagnostics));
        assert.equal(read.ast.kind, family);
        const conversion = convert(read.ast.value);
        assert.ok(Array.isArray(conversion.diagnostics));
      });

      if (option !== undefined) {
        test("an empty limits object is the default", () => {
          assert.deepStrictEqual(readDiagram(source, { [option]: {} }), read);
        });

        test("a limit stops the read with a diagnostic", () => {
          const limited = readDiagram(source, { [option]: limit });
          const after = limited.diagnostics.length > 0 ? limited : convert(limited.ast.value, { limits: limit });
          assert.ok(after.diagnostics.length > 0, JSON.stringify(limited));
        });

        test("a number that is not an integer names the limit", () => {
          const [name] = Object.keys(limit);
          assert.equal(
            refusal(() => readDiagram(source, { [option]: { [name]: 2.5 } })),
            `options.${option}.${name}: an integer in the 32-bit signed range`,
          );
        });
      }

      test("an unknown kind names the permitted alternatives", () => {
        assert.match(refusal(() => printDiagram({ ...read.ast, kind: "Gantt" })), /^parsedDiagram\.kind: one of "State"/);
      });

      test("a missing required property names it", () => {
        const { statements, ...rest } = read.ast.value;
        const message = refusal(() => printDiagram({ kind: family, value: rest }));
        assert.match(message, /^parsedDiagram\.value\.[a-zA-Z]+: a value$/);
      });

      test("a call after an input error gives the correct result", () => {
        refusal(() => printDiagram({ kind: family, value: 7 }));
        assert.deepStrictEqual(readDiagram(source), read);
      });
    });
  }
});

describe("code lists", () => {
  const names = Object.keys(mermaid).filter((name) => name.endsWith("DiagnosticCodes") || name === "diagnosticCodes");

  test("each code list is a frozen array of strings", () => {
    assert.equal(names.length, 14);
    for (const name of names) {
      const codes = mermaid[name];
      assert.ok(Object.isFrozen(codes), name);
      assert.ok(codes.length > 0, name);
      assert.ok(codes.every((code) => typeof code === "string"), name);
    }
    assert.equal(typeof mermaid.maxMetadataDepth, "number");
  });

  test("a diagnostic of a read has a code of the list of its family", () => {
    const { diagnostics } = readDiagram("stateDiagram-v2\n    A --> \n");
    assert.ok(diagnostics.length > 0);
    for (const diagnostic of diagnostics) {
      assert.ok(mermaid.stateDiagnosticCodes.includes(diagnostic.code), diagnostic.code);
    }
  });
});

// Design TEST-2 of add-npm-wasm-entry: the WebAssembly package has the exports, the values
// and the validation errors of the JavaScript package.
describe("the JavaScript package and this package", { skip: packageDir === "package" && "the JavaScript package" }, () => {
  const sources = {
    State: "stateDiagram-v2\n    [*] --> A\n    A --> B\n",
    Flowchart: "flowchart LR\n    A --> B\n",
    Swimlane: "swimlane-beta LR\n  subgraph Sales\n    a[A]\n  end\n  a --> a\n",
    Zenuml: "zenuml\nA.start() {\n  B.go()\n}\n",
    Architecture: "architecture-beta\n    service a(server)[A]\n    service b(server)[B]\n    a:R --> L:b\n",
    Sequence: "sequenceDiagram\n    A->>B: hello\n",
  };

  async function javascript() {
    return import("../package/mermaid.js");
  }

  function failure(call) {
    try {
      call();
    } catch (error) {
      return error;
    }
    assert.fail("no error");
  }

  test("the root entry points have the same version and library version", async () => {
    const js = await import("../package/index.js");
    const own = await import(`../${packageDir}/index.js`);
    assert.deepStrictEqual(Object.keys(own).sort(), Object.keys(js).sort());
    assert.equal(own.version, js.version);
    assert.equal(own.libraryVersion, js.libraryVersion);
    assert.equal(own.DiagramsInputError, mermaid.DiagramsInputError);
  });

  test("the exports and the values are the same", async () => {
    const js = await javascript();
    assert.deepStrictEqual(Object.keys(mermaid).sort(), Object.keys(js).sort());
    for (const [name, value] of Object.entries(js)) {
      if (typeof value === "function") assert.equal(typeof mermaid[name], "function", name);
      else assert.deepStrictEqual(mermaid[name], value, name);
    }
    assert.equal(mermaid.DiagramsInputError.name, js.DiagramsInputError.name);
  });

  test("each validation error has the class, path and message of the JavaScript entry point", async () => {
    const js = await javascript();
    const cycle = {};
    cycle.self = cycle;
    const calls = [
      (m) => m.readDiagram(42),
      (m) => m.readDiagram(sources.State, { stateLimits: { states: 1.5 } }),
      (m) => m.readDiagram(sources.State, { stateLimits: new Map() }),
      (m) => m.readDiagram(sources.State, { stateLimit: {} }),
      (m) => m.renderSvg(sources.State, { idPrefix: () => "x" }),
      (m) => m.renderSvg(sources.State, cycle),
      (m) => m.printDiagram({ kind: "Gantt" }),
    ];
    for (const [family, source] of Object.entries(sources)) {
      const { ast } = js.readDiagram(source);
      const { statements, ...rest } = ast.value;
      calls.push((m) => m.printDiagram({ kind: family, value: rest }));
      calls.push((m) => m.printDiagram({ kind: family, value: 7 }));
      calls.push((m) => m.printDiagram({ ...ast, value: { ...ast.value, statements: [{ kind: { kind: "Gantt" } }] } }));
    }
    for (const call of calls) {
      const expected = failure(() => call(js));
      const actual = failure(() => call(mermaid));
      assert.ok(expected instanceof js.DiagramsInputError, String(expected));
      // Each package has its own runtime and so its own error class (design API-1).
      assert.ok(actual instanceof mermaid.DiagramsInputError, String(actual));
      assert.ok(actual instanceof TypeError, String(actual));
      assert.equal(actual.name, expected.name);
      assert.deepStrictEqual(
        { path: actual.path, expected: actual.expected, message: actual.message },
        { path: expected.path, expected: expected.expected, message: expected.message },
      );
    }
  });

  test("many calls of each operation give the results of the JavaScript entry point", async () => {
    const js = await javascript();
    const converters = {
      State: "toState",
      Flowchart: "toFlowchart",
      Swimlane: "toSwimlane",
      Zenuml: "toZenumlSequence",
      Architecture: "toArchitecture",
      Sequence: "toSequence",
    };
    for (let i = 0; i < 200; i++) {
      for (const [family, source] of Object.entries(sources)) {
        const text = `${source}%% ${i}\n`;
        const read = mermaid.readDiagram(text);
        assert.deepStrictEqual(read, js.readDiagram(text));
        assert.deepStrictEqual(mermaid.printDiagram(read.ast), js.printDiagram(read.ast));
        assert.deepStrictEqual(mermaid[converters[family]](read.ast.value), js[converters[family]](read.ast.value));
        if (i % 50 === 0) assert.deepStrictEqual(mermaid.renderSvg(text), js.renderSvg(text));
      }
    }
  });
});
