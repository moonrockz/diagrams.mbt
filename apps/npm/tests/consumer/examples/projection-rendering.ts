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
