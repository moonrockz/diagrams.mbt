---
title: Diagram observations and projections
summary: Observe any Mermaid diagram, fold application events and render a derived view.
order: 3
---
# Diagram observations and projections

These functions expose the observation, projection and themed rendering
contracts of `add-reactive-diagram-projections` for every Mermaid family that
converts to a shared model: flowchart, state, sequence, ZenUML, swimlane and
architecture. The [core guide](../guides/reactive-flowcharts.md) explains the
model, theme and execution boundaries; the
[decisions guide](../guides/decisions-and-execution.md) explains sessions.

## Observe structure

`walk(source, consume, options?)` pushes typed observations to a synchronous
callback. Return `"Continue"` (or nothing), `"SkipChildren"` after an enter, or
`"Stop"`. The callback stays in JavaScript; data crosses the generated codec
boundary. The wrapper closes the cursor even when a callback throws and
rethrows the original exception. A Promise is an invalid control value.

Each observation has a `phase` (`"Enter"` or `"Leave"`), an `ordinal`, an
optional `parent` ordinal, the containment `path` and the `element`. Elements
are nested by family: `element.kind` is the family (`"Flowchart"`, `"State"`,
`"Sequence"`, `"Swimlane"`, `"Architecture"`, …) and `element.value.kind` the
element kind in that family (`"Node"`, `"Group"`, `"Participant"`, …). Ordinal 0
is the diagram itself. The containment order of each family is documented in
the core guide.

`openTraversal(source, options?)` returns a session token, diagnostics and an
optional error. `nextTraversal` returns one observation; its control applies
before the next descendant is visited. `nextTraversalBatch` returns up to 256
observations by default (1–4096 accepted) and shares the same cumulative
budget; a batch cannot prune within itself. Call `closeTraversal` in a
`finally` block when you drive a session by hand; terminal outcomes also
release it. Tokens belong to the entry point that created them. Ordinals are
stable for the same source and options, but they are not global identities.
A source that does not convert returns diagnostics; `walk` returns `"Failed"`.
The options `elementsLimit`, `observationsLimit` and `depthLimit` bound index
construction and traversal.

## Project and render

`renderProjection(source, { overrides, mode, idPrefix })` and
`projectView(source, { overrides, mode })` take override data addressed by
`ordinal`. An override may set `label`, `shape`, `status` (`"Active"`,
`"Selected"`, `"Warning"`, `"Failed"`), the paints `fill`, `stroke` and `ink`,
`hidden`, `collapsed` and keyed `decorations` (an `Outline` or a `Badge`). A
paint is a status role, a `Literal` CSS color or `Variants` with a dark and a
light color. Omitted properties inherit; later overrides win per property, and
a decoration replaces an earlier one with the same key. Labels, shapes, hiding
and collapse reach layout where the family supports them; an unsupported
property produces a `projection/unsupported-override` warning. With no
overrides `renderProjection` returns the same bytes as `renderSvg`. An unknown
ordinal is an error with the code `projection/invalid-input`.

`projectView` returns the visuals for a custom renderer. Each visual has a key
(`"<ordinal>/body"` or `"<ordinal>/decoration/<key>"`), its role, family,
kind, element id, projected label and shape, hidden and collapsed state,
`collapsedInto` and the resolved `baselineDark`, `baselineLight`,
`composedDark` and `composedLight` colors of the classic theme. Status colors
follow the theme: removing an override restores the current baseline, never a
cached color. Low contrast is reported with `projection/contrast`.

Each call recomputes from source. The npm functions use the classic theme;
custom themes, status schemes and render policies are available to MoonBit
consumers.

## Policies

A `Policy` maps an entered observation to partial override data (without the
ordinal), an array of them, or nothing. `overrides(source, policies)` runs the
policies over one walk and returns their overrides in policy order, so a later
policy wins. `renderWith(source, policies, options?)` and
`projectWith(source, policies, options?)` render or project those overrides
after any `options.overrides`.

## Render failure and recovery

External events fold into application state. Render a fresh projection from
that state; recovery omits the override and restores the baseline.

<!-- example: projection-rendering.ts -->
```ts
import { renderProjection, walk } from "@moonrockz/diagrams/mermaid";

type State = "ready" | "failed";
type Event = "failure" | "recovery";
const evolve = (_state: State, event: Event): State => event === "failure" ? "failed" : "ready";
const source = "flowchart LR\n A[Work] --> B[Done]\n";

// Find the ordinal of node A once; ordinals are stable for the same source.
let work = -1;
walk(source, observation => {
  const element = observation.element;
  if (observation.phase === "Enter" && element.kind === "Flowchart"
    && element.value.kind === "Node" && element.value.value.id === "A") {
    work = observation.ordinal;
    return "Stop";
  }
});

const render = (state: State) => renderProjection(source, {
  overrides: state === "failed"
    ? [{ ordinal: work, status: "Failed", label: "Work needs attention", shape: "diamond" }]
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
request and renders the replayed state through a policy. Replay has no effect
handler. It prints `Work`, `Done`, then `1 done true true`.

<!-- example: projection.ts -->
```ts
import { createDecider, projectWith, renderWith, walk, type Policy } from "@moonrockz/diagrams/mermaid";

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
walk(source, observation => {
  const element = observation.element;
  if (observation.phase === "Enter" && element.kind === "Flowchart" && element.value.kind === "Node") {
    console.log(element.value.value.label);
  }
});
const decision = decider.handle(decider.initial, "activate");
const actions: string[] = [];
for (const event of decision.events) {
  if (event === "action-requested") actions.push("work requested");
}
const completed = decider.handle(decision.state, "complete");
const replayed = decider.replay(decider.initial, [...decision.events, ...completed.events]);

// A policy maps an entered element to a partial override; later policies win.
const highlight = (state: State): Policy => observation => {
  const element = observation.element;
  if (element.kind !== "Flowchart" || element.value.kind !== "Node" || element.value.value.id !== "A") return;
  return state === "active"
    ? { status: "Active" }
    : { decorations: [{ key: "done", decoration: { kind: "Badge", values: ["✓", { kind: "Status", value: "Selected" }] } }] };
};
const rendered = renderWith(source, [highlight(replayed)]);
const view = projectWith(source, [highlight(replayed)], { mode: { kind: "Fixed", value: "Dark" } });
console.log(actions.length, replayed, rendered.output?.startsWith("<svg"), view.visuals.length > 0);
```

The installed package exports `@moonrockz/diagrams/mermaid`. The local Wasm
build of the same facade, `mermaid-wasm.js`, returns equal observations, views
and SVG; `mise run test:npm` runs the tests against both builds. Packaging the
Wasm build as an installed entry point is the separate change
`add-npm-wasm-entry`. `mise run test:npm-consumer` compiles and runs these
strict TypeScript examples from the packed package.

Run `mise run measure:projection` for the reproducible
[crossing, serialization, rendering and disposal measurements](../../apps/npm/PROJECTION-MEASUREMENTS.md).
