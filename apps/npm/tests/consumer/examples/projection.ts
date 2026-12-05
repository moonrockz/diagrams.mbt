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
