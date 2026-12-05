---
title: Flowchart observations and projections
summary: Observe flowchart structure, fold application events and render a derived view.
order: 3
---
# Flowchart observations and projections

These APIs are the first flowchart slice of `add-reactive-diagram-projections`.
They are available in builds of this checkout; package publication is separate.
The [core guide](../guides/reactive-flowcharts.md) explains the model, theme and
execution boundaries.

`walkFlowchart` pushes typed observations to a synchronous callback. Return
`"Continue"` (or nothing), `"SkipChildren"` after an enter, or `"Stop"`. The
callback stays in JavaScript; data crosses the generated codec boundary.
The wrapper closes the cursor even when a callback throws and preserves the
original exception. Returning a Promise is an invalid control value.

`openFlowchartTraversal` returns a session token, diagnostics and an optional
error. `nextTraversal` returns one observation; its control applies before the
next descendant is visited. `nextTraversalBatch` returns up to 256 observations
by default (1–4096 accepted), sharing the same cumulative budget. A batch cannot
apply consumer pruning within that batch. Always use `closeTraversal` in a
`finally` block when manually driving a session; terminal outcomes also release
it. Tokens belong to the entry-point instance that created them. Do not mix
tokens across imports or treat element ordinals as global identities. A failed
open returns diagnostics; the convenience walker returns `"Failed"`.

`renderFlowchartProjection` takes Mermaid flowchart source, optional node
overrides, SVG mode and ID prefix. Omitted overrides inherit the baseline.
`index` is the index in the converted flowchart's node array. Labels and shapes
affect layout. Each call recomputes from source. This initial npm slice uses the
existing default theme; custom Theme/StatusScheme inputs are currently exposed
by the MoonBit renderer.

## Render failure and recovery

External events fold into application state. Render a fresh projection from that
state; recovery omits the override and restores the baseline.

<!-- example: projection-rendering.ts -->
```ts
import { renderFlowchartProjection } from "@moonrockz/diagrams/mermaid";

type State = "ready" | "failed";
type Event = "failure" | "recovery";
const evolve = (_state: State, event: Event): State => event === "failure" ? "failed" : "ready";
const source = "flowchart LR\n A[Work] --> B[Done]\n";
const render = (state: State) => renderFlowchartProjection(source, {
  overrides: state === "failed"
    ? [{ index: 0, status: "Failed", label: "Work needs attention", shape: "diamond" }]
    : [],
});

const baseline = render("ready");
const failedState = evolve("ready", "failure");
const failed = render(failedState);
const recovered = render(evolve(failedState, "recovery"));
console.log(failed.output?.includes("Work needs attention")); // true
console.log(recovered.output === baseline.output); // true
```

## Record an action explicitly

The example below walks labels, explicitly activates a decider, records one
request and projects the resulting state. Replay has no effect handler. It
prints `Work`, `Done`, then `1 done true`.

<!-- example: projection.ts -->
```ts
import { createDecider, renderFlowchartProjection, walkFlowchart } from "@moonrockz/diagrams/mermaid";

type Command = "activate" | "complete";
type Event = "activated" | "action-requested" | "completed";
type State = "idle" | "active" | "done";

const decider = createDecider<Command, Event, State>({
  initial: "idle",
  decide: (command, state) => command === "activate" && state === "idle"
    ? ["activated", "action-requested"]
    : command === "complete" && state === "active" ? ["completed"] : [],
  evolve: (state, event) => event === "activated" ? "active" : event === "completed" ? "done" : state,
});

const source = "flowchart LR\n A[Work] --> B[Done]\n";
walkFlowchart(source, observation => {
  if (observation.phase === "Enter" && observation.element.kind === "Node") {
    console.log(observation.element.value.label);
  }
});
const decision = decider.handle(decider.initial, "activate");
const actions: string[] = [];
for (const event of decision.events) {
  if (event === "action-requested") actions.push("work requested");
}
const completed = decider.handle(decision.state, "complete");
const replayed = decider.replay(decider.initial, [...decision.events, ...completed.events]);
const rendered = renderFlowchartProjection(source, {
  overrides: replayed === "active" ? [{ index: 0, status: "Active" }] : [],
});
console.log(actions.length, replayed, rendered.output?.startsWith("<svg"));
```

The same host functions wrap the generated JavaScript and local Wasm builds
from #66. `mise run test:npm` checks the strict TypeScript example and tests
both builds. Final installed Wasm entry-point packaging remains in
`add-npm-wasm-entry`; this slice does not change exports or package versions.

Run `mise run measure:projection` for the reproducible
[crossing, serialization, rendering and disposal measurements](../../apps/npm/PROJECTION-MEASUREMENTS.md).
