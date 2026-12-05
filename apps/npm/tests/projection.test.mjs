import assert from "node:assert/strict";
import { test } from "node:test";
// DIAGRAMS_NPM_PACKAGE names the package directory: `package` (JavaScript, the
// default) or `package-wasm`. The other package is the parity reference.
const packageDir = process.env.DIAGRAMS_NPM_PACKAGE ?? "package";
const api = await import(`../${packageDir}/mermaid.js`);
const other = await import(`../${packageDir === "package" ? "package-wasm" : "package"}/mermaid.js`);
const source = "flowchart TD\n subgraph G\n A[First] --> B[Second]\n end\n C[Outside]\n";

// One source per Mermaid family that the facade converts to a shared model.
const families = {
  Flowchart: source,
  State: "stateDiagram-v2\n [*] --> Idle\n Idle --> Busy\n",
  Sequence: "sequenceDiagram\n    A->>B: hello\n    B-->>A: hi\n",
  Zenuml: "zenuml\nA.start() {\n  B.go()\n}\n",
  Swimlane: "swimlane-beta LR\n  subgraph Sales\n    a[A]\n    b[B]\n  end\n  a --> b\n",
  Architecture: "architecture-beta\n    service a(server)[A]\n    service b(server)[B]\n    a:R --> L:b\n",
};

const modes = [{ kind: "Adaptive" }, { kind: "Fixed", value: "Dark" }, { kind: "Fixed", value: "Light" }];

function ordinalOf(text, predicate) {
  let found;
  api.walk(text, observation => {
    if (observation.phase === "Enter" && predicate(observation.element)) {
      found = observation.ordinal;
      return "Stop";
    }
  });
  assert.notEqual(found, undefined);
  return found;
}

const flowchartNode = id => element =>
  element.kind === "Flowchart" && element.value.kind === "Node" && element.value.value.id === id;

test("push and pull agree, with control before descendants", () => {
  const isGroup = e => e.kind === "Flowchart" && e.value.kind === "Group";
  const seen = [];
  const outcome = api.walk(source, event => {
    seen.push(event);
    if (event.phase === "Enter" && isGroup(event.element)) return "SkipChildren";
  });
  const { session } = api.openTraversal(source);
  const pulled = [];
  let control = "Continue";
  for (;;) {
    const step = api.nextTraversal(session, { control });
    if (!step.observation) { assert.equal(step.outcome, outcome); break; }
    pulled.push(step.observation);
    control = step.observation.phase === "Enter" && isGroup(step.observation.element) ? "SkipChildren" : "Continue";
  }
  assert.deepEqual(pulled, seen);
  assert.equal(outcome, "Completed");
  assert.ok(!seen.some(e => flowchartNode("A")(e.element)));
  assert.ok(seen.some(e => isGroup(e.element) && e.phase === "Leave"));
  assert.equal(api.nextTraversal(session).error, "closed-session");
});

test("nested walks, callback failures and stop release sessions", () => {
  const error = new Error("consumer failed");
  for (let i = 0; i < 1030; ++i) {
    assert.throws(() => api.walk("flowchart TD\n A\n", () => { throw error; }), e => e === error);
  }
  let count = 0;
  assert.equal(api.walk(source, () => {
    count++;
    assert.equal(api.walk(source, () => "Stop"), "Stopped");
    return "Stop";
  }), "Stopped");
  assert.equal(count, 1);
  assert.equal(api.walk(source, () => {}, { observationsLimit: 2 }), "LimitExceeded");
});

test("every Mermaid family walks, projects and renders its baseline unchanged", () => {
  for (const [family, text] of Object.entries(families)) {
    const observations = [];
    assert.equal(api.walk(text, o => { observations.push(o); }), "Completed", family);
    const enters = observations.filter(o => o.phase === "Enter");
    assert.equal(enters.length * 2, observations.length, family);
    assert.equal(enters[0].ordinal, 0, family);
    assert.equal(enters[0].parent, undefined, family);
    for (const mode of modes) {
      assert.deepEqual(api.renderProjection(text, { mode }), api.renderSvg(text, { mode }), family);
    }
    // A failure status changes the resolved colors of the target only.
    const target = enters[enters.length > 1 ? 1 : 0].ordinal;
    const view = api.projectView(text, { overrides: [{ ordinal: target, status: "Failed" }] });
    assert.equal(view.error, undefined, family);
    const body = view.visuals.find(v => v.key === `${target}/body`);
    assert.equal(body.appearance.status, "Failed", family);
    assert.notDeepEqual(body.composedDark, body.baselineDark, family);
    const repainted = api.renderProjection(text, { overrides: [{ ordinal: target, status: "Failed" }] });
    assert.notEqual(repainted.output, api.renderSvg(text).output, family);
    const plain = api.projectView(text);
    assert.deepEqual(plain.visuals.map(v => v.composedDark), plain.visuals.map(v => v.baselineDark), family);
  }
});

test("both entry points give equal observations, views and SVG", () => {
  for (const [family, text] of Object.entries(families)) {
    const collect = m => { const seen = []; m.walk(text, o => { seen.push(o); }); return seen; };
    assert.deepEqual(collect(api), collect(other), family);
    const overrides = [{ ordinal: 0, status: "Warning" }];
    assert.deepEqual(api.projectView(text, { overrides }), other.projectView(text, { overrides }), family);
    assert.deepEqual(api.renderProjection(text, { overrides }), other.renderProjection(text, { overrides }), family);
  }
});

test("failure projection and recovery preserve the current baseline", () => {
  const a = ordinalOf(source, flowchartNode("A"));
  for (const mode of modes) {
    const baseline = api.renderSvg(source, { mode });
    assert.deepEqual(api.renderProjection(source, { mode }), baseline);
    const failed = api.renderProjection(source, {
      mode,
      overrides: [{ ordinal: a, status: "Failed", label: "Failure detail", shape: "diamond" }],
    });
    assert.ok(failed.output.includes("Failure detail"));
    assert.ok(failed.output.includes('data-shape="diamond"'));
    assert.notEqual(failed.output, baseline.output);
    assert.deepEqual(api.renderProjection(source, { mode, overrides: [] }), baseline);
  }
});

test("decorations, literal paints and invalid ordinals", () => {
  const a = ordinalOf(source, flowchartNode("A"));
  const rendered = api.renderProjection(source, {
    mode: { kind: "Fixed", value: "Dark" },
    overrides: [{
      ordinal: a,
      fill: { kind: "Literal", value: "#204060" },
      decorations: [
        { key: "selection", decoration: { kind: "Outline", value: { kind: "Status", value: "Selected" } } },
        { key: "failure", decoration: { kind: "Badge", values: ["!", { kind: "Status", value: "Failed" }] } },
      ],
    }],
  });
  assert.ok(rendered.output.includes(`data-projection-key="${a}/decoration/selection"`));
  assert.ok(rendered.output.includes(`data-projection-key="${a}/decoration/failure"`));
  assert.ok(rendered.output.toLowerCase().includes("#204060"));
  const view = api.projectView(source, { overrides: [{ ordinal: a, decorations: [{ key: "selection", decoration: { kind: "Outline", value: { kind: "Status", value: "Selected" } } }] }] });
  const decoration = view.visuals.find(v => v.key === `${a}/decoration/selection`);
  assert.deepEqual(decoration.role, { kind: "Decoration", value: "selection" });
  assert.equal(decoration.ordinal, a);
  const invalid = api.renderProjection(source, { overrides: [{ ordinal: 999 }] });
  assert.equal(invalid.output, undefined);
  assert.ok(invalid.diagnostics.some(d => d.code === "projection/invalid-input"));
  assert.equal(api.projectView(source, { overrides: [{ ordinal: 999 }] }).error, "invalid-input");
});

test("host policies run per element in order and later policies win", () => {
  const calls = [];
  const policies = [
    observation => {
      calls.push(observation.ordinal);
      return flowchartNode("A")(observation.element) ? { status: "Failed", label: "first" } : undefined;
    },
    observation => flowchartNode("A")(observation.element) ? [{ label: "second" }] : undefined,
  ];
  const overrides = api.overrides(source, policies);
  const a = ordinalOf(source, flowchartNode("A"));
  assert.deepEqual(overrides, [{ status: "Failed", label: "first", ordinal: a }, { label: "second", ordinal: a }]);
  assert.equal(new Set(calls).size, calls.length);
  const view = api.projectWith(source, policies);
  assert.equal(view.visuals.find(v => v.key === `${a}/body`).label, "second");
  const svg = api.renderWith(source, policies).output;
  assert.ok(svg.includes("second"));
  assert.throws(() => api.overrides(source, [1]), TypeError);
  assert.throws(() => api.renderWith("flowchart TD\n A -->\n", [() => {}]), /Failed/);
});

test("observational batches share the cursor and cumulative limit", () => {
  const expected = [];
  api.walk(source, event => { expected.push(event); });
  const opened = api.openTraversal(source);
  assert.equal(opened.error, undefined);
  const actual = [];
  for (;;) {
    const batch = api.nextTraversalBatch(opened.session, { count: 3 });
    actual.push(...batch.observations);
    if (batch.outcome !== "Running") {
      assert.equal(batch.outcome, "Completed");
      break;
    }
  }
  assert.deepEqual(actual, expected);
  assert.equal(api.closeTraversal(opened.session), false);
  const limited = api.openTraversal(source, { observationsLimit: 3 });
  assert.equal(api.nextTraversalBatch(limited.session, { count: 2 }).observations.length, 2);
  const last = api.nextTraversalBatch(limited.session, { count: 2 });
  assert.equal(last.observations.length, 1);
  assert.equal(last.outcome, "LimitExceeded");
  assert.equal(api.closeTraversal(limited.session), false);
  const invalid = api.openTraversal(source);
  assert.equal(api.nextTraversalBatch(invalid.session, { count: 0 }).error, "invalid-batch-size");
  assert.equal(api.closeTraversal(invalid.session), false);
  assert.equal(api.walk("flowchart TD\n A -->\n", () => {}), "Failed");
  assert.ok(api.openTraversal("flowchart TD\n A -->\n").diagnostics.length > 0);
});

test("activation and recorded actions are separate from replay and rendering", () => {
  let decisions = 0;
  const decider = api.createDecider({
    initial: "idle",
    decide(command, state) {
      decisions++;
      if (command === "activate" && state === "idle") return ["activated", "action-requested"];
      if (command === "complete" && state === "active") return ["completed"];
      return [];
    },
    evolve(state, event) {
      return event === "activated" ? "active" : event === "completed" ? "done" : state;
    },
  });
  const activated = decider.handle(decider.initial, "activate");
  const calls = [];
  for (const event of activated.events) if (event === "action-requested") calls.push("called");
  const completed = decider.handle(activated.state, "complete");
  assert.equal(decider.replay(decider.initial, [...activated.events, ...completed.events]), "done");
  api.renderProjection(source);
  assert.equal(decisions, 2);
  assert.deepEqual(calls, ["called"]);
});
