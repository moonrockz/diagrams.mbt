import { createDecider, createSession, type Decision } from "@moonrockz/diagrams/mermaid";

type Task = { readonly name: string; readonly route: "check" | "publish" };
type Job = { readonly task: string; readonly route: Task["route"] };
type Event =
  | { readonly kind: "started"; readonly task: string }
  | { readonly kind: "finished"; readonly task: string; readonly detail: string }
  | { readonly kind: "failed"; readonly task: string; readonly reason: string };
type State = { readonly log: readonly string[] };

const decider = createDecider<Decision.Signal<Task, Job, string>, Event, State>({
  initial: { log: [] },
  decide: signal => {
    switch (signal.kind) {
      case "Activation": return [{ kind: "started", task: signal.command.name }];
      case "Success": return [{ kind: "finished", task: signal.request.action.task, detail: signal.value }];
      case "Failure": {
        const { failure } = signal;
        const reason = failure.kind === "MissingHandler" ? `no handler for ${failure.route}` : failure.message;
        return [{ kind: "failed", task: signal.request.action.task, reason }];
      }
    }
  },
  evolve: (state, event) => ({ log: [...state.log, `${event.kind} ${event.task}`] }),
});

const session: Decision.Session<Task, Event, State, Job, string> = createSession<Task, Event, State, Job, string>({
  decider,
  actions: task => [{ task: task.name, route: task.route }],
  dispatcher: {
    route: job => job.route,
    handlers: {
      check: request => `checked ${request.action.task}`,
      publish: async () => { throw new Error("registry offline"); },
    },
  },
  limits: { steps: 10 },
});

// Nothing runs until the caller activates a task.
session.activate({ name: "lint", route: "check" });
session.activate({ name: "release", route: "publish" });
void session.idle().then(() => {
  console.log(session.snapshot().state.log.join(", "));
  // A completion for a request that already completed is rejected.
  const first = session.log().find(record => record.kind === "Requested");
  if (first?.kind === "Requested") {
    const [late] = session.complete(first.request.id, { kind: "Succeeded", value: "again" });
    console.log(late?.kind === "Rejected" ? late.rejection.kind : "accepted");
  }
  console.log(JSON.stringify(session.replay(session.log()).state) === JSON.stringify(session.snapshot().state));
  session.dispose();
});
