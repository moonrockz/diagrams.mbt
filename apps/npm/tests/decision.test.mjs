import assert from "node:assert/strict";
import { test } from "node:test";
const api = await import(`../${process.env.DIAGRAMS_NPM_PACKAGE ?? "package"}/mermaid.js`);
const { createDecider, createSession, waitForInput } = api;

// Consumer-defined vocabulary: tasks are activated, jobs are requested.
const board = (counter = { decisions: 0 }) => createDecider({
  initial: Object.freeze({ started: [], finished: [], broken: [] }),
  decide(signal) {
    counter.decisions++;
    switch (signal.kind) {
      case "Activation": return [{ kind: "started", task: signal.command.name }];
      case "Success": return [{ kind: "finished", task: signal.request.action.task, value: signal.value }];
      case "Failure": return [{ kind: "broken", task: signal.request.action.task, failure: signal.failure }];
    }
  },
  evolve(state, event) {
    switch (event.kind) {
      case "started": return { ...state, started: [...state.started, event.task] };
      case "finished": return { ...state, finished: [...state.finished, event.task] };
      case "broken": return { ...state, broken: [...state.broken, [event.task, event.failure]] };
    }
  },
});
const jobs = task => [{ task: task.name, route: task.route ?? task.name, label: task.label ?? "" }];
const dispatcher = handlers => ({ route: job => job.route, handlers });
const requested = transitions => transitions
  .flatMap(t => t.kind === "Applied" ? t.records : [])
  .find(r => r.kind === "Requested").request;

test("explicit activation records the request and waits for completion", () => {
  const session = createSession({ decider: board(), actions: jobs });
  const activated = session.activate({ name: "review" });
  assert.equal(activated.length, 1);
  assert.equal(activated[0].kind, "Applied");
  assert.deepEqual(activated[0].records.map(r => r.kind), ["Activated", "Emitted", "Requested"]);
  const { id } = requested(activated);
  assert.deepEqual(id, { session: session.id, ordinal: 0 });
  assert.equal(session.snapshot().pending.length, 1);
  assert.deepEqual(session.status(), { kind: "Open" });
  assert.equal(session.steps(), 0);
  assert.equal(waitForInput().length, 0);
  const completed = session.complete(id, { kind: "Succeeded", value: "approved" });
  assert.deepEqual(completed[0].records.map(r => r.kind), ["Completed", "Emitted"]);
  assert.deepEqual(session.snapshot().state.finished, ["review"]);
  assert.equal(session.snapshot().pending.length, 0);
  assert.ok(Object.isFrozen(completed) && Object.isFrozen(completed[0]));
});

test("code-like labels and guards stay inert data", () => {
  const code = "${process.exit(1)}; globalThis.evaluated = true";
  const seen = [];
  const session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({ record: request => { seen.push(request.action.label); return request.action.label; } }),
  });
  session.activate({ name: code, route: "record", label: code });
  assert.deepEqual(seen, [code]);
  assert.equal(globalThis.evaluated, undefined);
  session.activate({ name: "x", route: code, label: code });
  assert.deepEqual(session.snapshot().state.broken, [["x", { kind: "MissingHandler", route: code }]]);
  assert.equal(seen.length, 1);
});

test("a thrown handler error becomes a correlated failure and is not retried", () => {
  const error = new Error("disk full");
  let calls = 0;
  const session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({ flaky: () => { calls++; throw error; } }),
  });
  const transitions = session.activate({ name: "build", route: "flaky" });
  const { id } = requested(transitions);
  assert.equal(calls, 1);
  const failure = transitions[1];
  assert.equal(failure.kind, "Applied");
  assert.deepEqual(failure.input.id, id);
  assert.equal(failure.input.completion.failure.kind, "HandlerFailed");
  assert.equal(failure.input.completion.failure.message, "disk full");
  assert.equal(failure.input.completion.failure.error, error);
  session.activate({ name: "deploy", route: "absent" });
  assert.equal(calls, 1);
  assert.deepEqual(session.snapshot().state.broken[1], ["deploy", { kind: "MissingHandler", route: "absent" }]);
  // An inherited property is not a registered handler.
  session.activate({ name: "proto", route: "toString" });
  assert.equal(session.snapshot().state.broken[2][1].kind, "MissingHandler");
});

test("duplicate, unknown, foreign and closed-session completions are rejected", () => {
  const counter = { decisions: 0 };
  const first = createSession({ decider: board(counter), actions: jobs });
  const second = createSession({ decider: board(counter), actions: jobs });
  assert.notEqual(first.id, second.id);
  const a = requested(first.activate({ name: "a" })).id;
  const b = requested(second.activate({ name: "b" })).id;
  first.activate({ name: "c" });
  first.complete(a, { kind: "Succeeded", value: "done" });
  const rejects = (session, input, kind) => {
    const before = session.snapshot();
    const length = session.log().length;
    const decisions = counter.decisions;
    const transitions = session.submit(input);
    assert.equal(transitions.length, 1);
    assert.equal(transitions[0].kind, "Rejected");
    assert.equal(transitions[0].rejection.kind, kind);
    assert.equal(session.snapshot(), before);
    assert.equal(session.log().length, length);
    assert.equal(counter.decisions, decisions);
  };
  rejects(first, { kind: "Complete", id: a, completion: { kind: "Succeeded", value: "again" } }, "Duplicate");
  rejects(first, { kind: "Complete", id: { session: first.id, ordinal: 99 }, completion: { kind: "Succeeded", value: 1 } }, "Unknown");
  rejects(first, { kind: "Complete", id: b, completion: { kind: "Succeeded", value: "foreign" } }, "Foreign");
  const c = first.snapshot().pending[0].id;
  first.stop();
  rejects(first, { kind: "Complete", id: c, completion: { kind: "Succeeded", value: "late" } }, "Closed");
  rejects(first, { kind: "Activate", command: { name: "d" } }, "Closed");
  assert.deepEqual(first.status(), { kind: "Stopped" });
  assert.deepEqual(second.status(), { kind: "Open" });
  assert.deepEqual(second.snapshot().state.started, ["b"]);
});

test("a reentrant submission queues behind the current transition", () => {
  const observed = [];
  let session;
  session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({
      nested: request => {
        observed.push(session.log().length);
        observed.push(session.activate({ name: "inner", route: "slow" }).length);
        observed.push(session.log().length);
        return request.action.task;
      },
      slow: () => new Promise(() => {}),
    }),
  });
  const transitions = session.activate({ name: "outer", route: "nested" });
  assert.deepEqual(observed, [3, 0, 3]);
  assert.deepEqual(transitions.map(t => [t.kind, t.input.kind]), [
    ["Applied", "Activate"], ["Applied", "Activate"], ["Applied", "Complete"],
  ]);
  assert.equal(transitions[1].input.command.name, "inner");
  assert.deepEqual(session.snapshot().state.finished, ["outer"]);
  session.dispose();
});

test("Promise completions enter the queue in arrival order", async () => {
  const resolvers = {};
  const session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({
      async: request => new Promise((resolve, reject) => { resolvers[request.action.task] = { resolve, reject }; }),
    }),
  });
  session.activate({ name: "first", route: "async" });
  session.activate({ name: "second", route: "async" });
  session.activate({ name: "third", route: "async" });
  assert.equal(session.snapshot().pending.length, 3);
  const error = new TypeError("rejected");
  resolvers.second.resolve("two");
  resolvers.third.reject(error);
  resolvers.first.resolve("one");
  await session.idle();
  assert.deepEqual(session.snapshot().state.finished, ["second", "first"]);
  const [[task, failure]] = session.snapshot().state.broken;
  assert.equal(task, "third");
  assert.equal(failure.kind, "HandlerFailed");
  assert.equal(failure.error, error);
  const completed = session.log().filter(r => r.kind === "Completed").map(r => r.request.action.task);
  assert.deepEqual(completed, ["second", "third", "first"]);
});

test("a cyclic progression policy stops at the step limit", () => {
  let calls = 0;
  const session = createSession({
    decider: board(),
    actions: jobs,
    progression: (_state, records) => records
      .filter(r => r.kind === "Completed")
      .map(r => ({ name: r.request.action.task === "a" ? "b" : "a", route: "run" })),
    dispatcher: dispatcher({ run: () => { calls++; return "ok"; } }),
    limits: { steps: 4 },
  });
  const transitions = session.activate({ name: "a", route: "run" });
  assert.deepEqual(session.status(), { kind: "Exhausted", limit: "Steps" });
  assert.equal(session.steps(), 4);
  assert.equal(calls, 5);
  assert.equal(transitions.length, 10);
  assert.deepEqual(session.snapshot().state.started, ["a", "b", "a", "b", "a"]);
  assert.equal(session.activate({ name: "a", route: "run" })[0].rejection.kind, "Closed");
  assert.equal(calls, 5);
});

test("stop halts dispatch, rejects late completion and does not undo running work", async () => {
  let resolve;
  let calls = 0;
  const session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({ remote: () => { calls++; return new Promise(r => { resolve = r; }); } }),
  });
  session.activate({ name: "upload", route: "remote" });
  assert.deepEqual(session.stop().map(t => t.kind), ["Applied"]);
  assert.equal(session.snapshot().pending.length, 1);
  resolve("late");
  await session.idle();
  assert.equal(session.snapshot().pending.length, 1);
  assert.deepEqual(session.snapshot().state.finished, []);
  assert.equal(session.activate({ name: "upload", route: "remote" })[0].rejection.kind, "Closed");
  assert.equal(calls, 1);
});

test("queue and event limits exhaust the session", () => {
  const events = createSession({ decider: board(), actions: jobs, limits: { events: 4 } });
  events.activate({ name: "a" });
  assert.deepEqual(events.activate({ name: "b" })[0].rejection, { kind: "LimitReached", limit: "Events" });
  assert.deepEqual(events.status(), { kind: "Exhausted", limit: "Events" });
  assert.equal(events.log().length, 3);
  const rejected = [];
  let queue;
  queue = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({
      burst: () => {
        for (let i = 0; i < 3; ++i) rejected.push(...queue.activate({ name: `n${i}`, route: "idle" }));
        return new Promise(() => {});
      },
    }),
    limits: { queued: 2 },
  });
  const transitions = queue.activate({ name: "burst" });
  assert.deepEqual(rejected.map(t => t.rejection), [{ kind: "LimitReached", limit: "Queue" }]);
  assert.deepEqual(transitions.map(t => t.kind), ["Applied", "Rejected", "Rejected"]);
  assert.throws(() => createSession({ decider: board(), limits: { steps: -1 } }), RangeError);
});

test("replay reconstructs state without deciding or invoking handlers", () => {
  const counter = { decisions: 0 };
  let calls = 0;
  const session = createSession({
    decider: board(counter),
    actions: jobs,
    dispatcher: dispatcher({ ok: () => { calls++; return "ok"; }, later: () => new Promise(() => {}) }),
  });
  session.activate({ name: "first", route: "ok" });
  const later = requested(session.activate({ name: "second", route: "later" })).id;
  session.complete(later, { kind: "Failed", failure: { kind: "HandlerFailed", message: "timeout", error: undefined } });
  session.activate({ name: "third", route: "later" });
  const decisions = counter.decisions;
  const replayed = session.replay(session.log());
  assert.deepEqual(replayed, session.snapshot());
  assert.equal(counter.decisions, decisions);
  assert.equal(calls, 1);
  session.dispose();
});

test("dispose is idempotent and later operations reject consistently", async () => {
  let resolve;
  const session = createSession({
    decider: board(),
    actions: jobs,
    dispatcher: dispatcher({ slow: () => new Promise(r => { resolve = r; }) }),
  });
  const { id } = requested(session.activate({ name: "x", route: "slow" }));
  session.dispose();
  session.dispose();
  assert.deepEqual(session.status(), { kind: "Disposed" });
  for (const transitions of [
    session.activate({ name: "y" }),
    session.complete(id, { kind: "Succeeded", value: 1 }),
    session.stop(),
  ]) {
    assert.deepEqual(transitions.map(t => t.rejection), [{ kind: "Closed" }]);
  }
  const length = session.log().length;
  resolve("late");
  await session.idle();
  assert.equal(session.log().length, length);
  assert.deepEqual(session.status(), { kind: "Disposed" });
});
