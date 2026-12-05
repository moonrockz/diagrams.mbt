import assert from "node:assert/strict";
import { test } from "node:test";
const api = await import(`../package/${process.env.DIAGRAMS_NPM_ENTRY ?? "mermaid"}.js`);
const source = "flowchart TD\n subgraph G\n A[First] --> B[Second]\n end\n C[Outside]\n";

test("push and pull agree, with control before descendants", () => {
  const seen = [];
  const outcome = api.walkFlowchart(source, event => {
    seen.push(event);
    if (event.phase === "Enter" && event.element.kind === "Group") return "SkipChildren";
  });
  const { session } = api.openFlowchartTraversal(source);
  const pulled = [];
  let control = "Continue";
  for (;;) {
    const step = api.nextTraversal(session, { control });
    if (!step.observation) { assert.equal(step.outcome, outcome); break; }
    pulled.push(step.observation);
    control = step.observation.phase === "Enter" && step.observation.element.kind === "Group" ? "SkipChildren" : "Continue";
  }
  assert.deepEqual(pulled, seen);
  assert.equal(outcome, "Completed");
  assert.ok(!seen.some(e => e.element.kind === "Node" && e.element.value.id === "A"));
  assert.ok(seen.some(e => e.element.kind === "Group" && e.phase === "Leave"));
  assert.equal(api.nextTraversal(session).error, "closed-session");
});

test("nested walks, callback failures and stop release sessions", () => {
  const error = new Error("consumer failed");
  for (let i = 0; i < 1030; ++i) {
    assert.throws(() => api.walkFlowchart("flowchart TD\n A\n", () => { throw error; }), e => e === error);
  }
  let count = 0;
  assert.equal(api.walkFlowchart(source, () => {
    count++;
    assert.equal(api.walkFlowchart(source, () => "Stop"), "Stopped");
    return "Stop";
  }), "Stopped");
  assert.equal(count, 1);
  assert.equal(api.walkFlowchart(source, () => {}, { observationsLimit: 2 }), "LimitExceeded");
});

test("failure projection and recovery preserve the current baseline", () => {
  for (const mode of [{ kind: "Adaptive" }, { kind: "Fixed", value: "Dark" }, { kind: "Fixed", value: "Light" }]) {
    const baseline = api.renderSvg(source, { mode });
    assert.deepEqual(api.renderFlowchartProjection(source, { mode }), baseline);
    const failed = api.renderFlowchartProjection(source, { mode, overrides: [{ index: 0, status: "Failed", label: "Failure detail", shape: "diamond" }] });
    assert.ok(failed.output.includes("Failure detail"));
    assert.ok(failed.output.includes('data-shape="diamond"'));
    assert.notEqual(failed.output, baseline.output);
    assert.deepEqual(api.renderFlowchartProjection(source, { mode, overrides: [] }), baseline);
  }
});

test("observational batches share the cursor and cumulative limit", () => {
  const expected = [];
  api.walkFlowchart(source, event => { expected.push(event); });
  const opened = api.openFlowchartTraversal(source);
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
  const limited = api.openFlowchartTraversal(source, { observationsLimit: 3 });
  assert.equal(api.nextTraversalBatch(limited.session, { count: 2 }).observations.length, 2);
  const last = api.nextTraversalBatch(limited.session, { count: 2 });
  assert.equal(last.observations.length, 1);
  assert.equal(last.outcome, "LimitExceeded");
  assert.equal(api.closeTraversal(limited.session), false);
  const invalid = api.openFlowchartTraversal(source);
  assert.equal(api.nextTraversalBatch(invalid.session, { count: 0 }).error, "invalid-batch-size");
  assert.equal(api.closeTraversal(invalid.session), false);
  assert.equal(api.walkFlowchart("stateDiagram-v2\n A --> B", () => {}), "Failed");
  assert.ok(api.openFlowchartTraversal("stateDiagram-v2\n A --> B").diagnostics.length > 0);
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
  api.renderFlowchartProjection(source);
  assert.equal(decisions, 2);
  assert.deepEqual(calls, ["called"]);
});
