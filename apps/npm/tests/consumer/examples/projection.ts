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
