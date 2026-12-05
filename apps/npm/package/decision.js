// Pure host-function adapter for the shared Decider contract. Effects are explicit.
export function createDecider({ initial, decide, evolve }) {
  if (typeof decide !== "function" || typeof evolve !== "function") {
    throw new TypeError("decide and evolve must be functions");
  }
  const replay = (state, events) => {
    for (const event of events) state = evolve(state, event);
    return state;
  };
  return Object.freeze({
    initial,
    replay,
    handle(state, command) {
      const events = Object.freeze(Array.from(decide(command, state)));
      return Object.freeze({ events, state: replay(state, events) });
    },
  });
}

// The execution session mirrors `moonrockz/diagrams/decision.Session`: explicit
// inputs, a bounded ordered queue, caller policies and a host dispatcher that
// invokes only registered handlers. It never retries, never cancels a running
// handler and gives no exactly-once delivery.

const freeze = Object.freeze;
const OPEN = freeze({ kind: "Open" });
const STOPPED = freeze({ kind: "Stopped" });
const DISPOSED = freeze({ kind: "Disposed" });
const CLOSED = freeze({ kind: "Closed" });
const EMPTY = freeze([]);
const LIMITS = freeze({ queued: 1024, events: 100000, steps: 10000 });
let sessions = 0;

/** The default progression policy: request nothing and wait for caller input. */
export function waitForInput() {
  return EMPTY;
}

function limitsOf(limits) {
  const result = { ...LIMITS };
  for (const name of Object.keys(LIMITS)) {
    const value = limits?.[name];
    if (value === undefined) continue;
    if (!Number.isInteger(value) || value < 0) {
      throw new RangeError(`limits.${name} must be a non-negative integer`);
    }
    result[name] = value;
  }
  return freeze(result);
}

function isThenable(value) {
  return value !== null && (typeof value === "object" || typeof value === "function")
    && typeof value.then === "function";
}

function handlerFailed(error) {
  const message = error instanceof Error ? error.message : String(error);
  return freeze({ kind: "Failed", failure: freeze({ kind: "HandlerFailed", message, error }) });
}

export function createSession(options) {
  const {
    decider,
    actions = () => EMPTY,
    progression = waitForInput,
    dispatcher,
    label = "session",
  } = options ?? {};
  if (decider === null || typeof decider !== "object"
    || typeof decider.handle !== "function" || typeof decider.replay !== "function") {
    throw new TypeError("decider must be a Decider");
  }
  if (typeof actions !== "function" || typeof progression !== "function") {
    throw new TypeError("actions and progression must be functions");
  }
  if (dispatcher !== undefined && (dispatcher === null || typeof dispatcher.route !== "function"
    || dispatcher.handlers === null || typeof dispatcher.handlers !== "object")) {
    throw new TypeError("dispatcher needs a route function and a handlers object");
  }
  const limits = limitsOf(options.limits);
  const id = `${String(label)}#${++sessions}`;
  const initial = freeze({ session: id, state: decider.initial, pending: EMPTY, issued: 0, stopped: false });
  let snapshot = initial;
  let status = OPEN;
  let draining = false;
  let steps = 0;
  const log = [];
  const queue = [];
  const inflight = new Set();

  const evolve = (current, record) => {
    switch (record.kind) {
      case "Emitted":
        return freeze({ ...current, state: decider.replay(current.state, [record.event]) });
      case "Requested":
        return freeze({
          ...current,
          pending: freeze([...current.pending, record.request]),
          issued: current.issued + 1,
        });
      case "Completed":
        return freeze({
          ...current,
          pending: freeze(current.pending.filter(p => p.id.ordinal !== record.request.id.ordinal)),
        });
      case "Stopped":
        return freeze({ ...current, stopped: true });
      default:
        return current;
    }
  };

  const decide = input => {
    switch (input?.kind) {
      case "Stop":
        return { records: [freeze({ kind: "Stopped" })] };
      case "Activate": {
        const { command } = input;
        const decision = decider.handle(snapshot.state, freeze({ kind: "Activation", command }));
        const records = [freeze({ kind: "Activated", command })];
        for (const event of decision.events) records.push(freeze({ kind: "Emitted", event }));
        let ordinal = snapshot.issued;
        for (const action of actions(command, decision.state)) {
          const request = freeze({ id: freeze({ session: id, ordinal: ordinal++ }), action });
          records.push(freeze({ kind: "Requested", request }));
        }
        return { records };
      }
      case "Complete": {
        const target = input.id;
        if (target?.session !== id) return { rejection: freeze({ kind: "Foreign", id: target }) };
        const request = snapshot.pending.find(p => p.id.ordinal === target.ordinal);
        if (request === undefined) {
          const issued = Number.isInteger(target.ordinal) && target.ordinal >= 0
            && target.ordinal < snapshot.issued;
          return { rejection: freeze({ kind: issued ? "Duplicate" : "Unknown", id: target }) };
        }
        const { completion } = input;
        let signal;
        if (completion?.kind === "Succeeded") {
          signal = freeze({ kind: "Success", request, value: completion.value });
        } else if (completion?.kind === "Failed") {
          signal = freeze({ kind: "Failure", request, failure: completion.failure });
        } else {
          throw new TypeError("a completion is Succeeded or Failed");
        }
        const records = [freeze({ kind: "Completed", request, completion })];
        for (const event of decider.handle(snapshot.state, signal).events) {
          records.push(freeze({ kind: "Emitted", event }));
        }
        return { records };
      }
      default:
        throw new TypeError("an input is Activate, Complete or Stop");
    }
  };

  const enqueue = input => {
    if (status !== OPEN) return CLOSED;
    if (queue.length >= limits.queued) {
      status = freeze({ kind: "Exhausted", limit: "Queue" });
      return freeze({ kind: "LimitReached", limit: "Queue" });
    }
    queue.push(input);
    return undefined;
  };

  // A completion that arrives after the current transition: from a synchronous
  // handler now, from a Promise in its settlement order.
  const arrive = (request, completion) => {
    if (status === DISPOSED) return;
    submit(freeze({ kind: "Complete", id: request.id, completion }));
  };

  const dispatch = request => {
    const route = dispatcher.route(request.action);
    const handler = Object.hasOwn(dispatcher.handlers, route) ? dispatcher.handlers[route] : undefined;
    if (typeof handler !== "function") {
      enqueue(freeze({
        kind: "Complete",
        id: request.id,
        completion: freeze({ kind: "Failed", failure: freeze({ kind: "MissingHandler", route }) }),
      }));
      return;
    }
    let result;
    try {
      result = handler(request);
    } catch (error) {
      enqueue(freeze({ kind: "Complete", id: request.id, completion: handlerFailed(error) }));
      return;
    }
    if (isThenable(result)) {
      const settled = Promise.resolve(result).then(
        value => arrive(request, freeze({ kind: "Succeeded", value })),
        error => arrive(request, handlerFailed(error)),
      ).finally(() => inflight.delete(settled));
      inflight.add(settled);
    } else {
      enqueue(freeze({ kind: "Complete", id: request.id, completion: freeze({ kind: "Succeeded", value: result }) }));
    }
  };

  const step = input => {
    if (status !== OPEN) return freeze({ kind: "Rejected", input, rejection: CLOSED });
    const { records, rejection } = decide(input);
    if (rejection !== undefined) return freeze({ kind: "Rejected", input, rejection });
    if (log.length + records.length > limits.events) {
      status = freeze({ kind: "Exhausted", limit: "Events" });
      return freeze({ kind: "Rejected", input, rejection: freeze({ kind: "LimitReached", limit: "Events" }) });
    }
    let next = snapshot;
    for (const record of records) next = evolve(next, record);
    snapshot = next;
    log.push(...records);
    if (next.stopped) status = STOPPED;
    const committed = freeze(records);
    // The transition is committed; dispatch its requests in order. Input that a
    // handler submits meanwhile waits in the queue behind this transition.
    if (dispatcher !== undefined) {
      for (const record of committed) {
        if (status !== OPEN) break;
        if (record.kind === "Requested") dispatch(record.request);
      }
    }
    if (status === OPEN) {
      for (const command of progression(snapshot.state, committed)) {
        if (status !== OPEN) break;
        if (steps >= limits.steps) {
          status = freeze({ kind: "Exhausted", limit: "Steps" });
          break;
        }
        steps += 1;
        enqueue(freeze({ kind: "Activate", command }));
      }
    }
    return freeze({ kind: "Applied", input, records: committed });
  };

  function submit(input) {
    const rejection = enqueue(input);
    if (rejection !== undefined) return freeze([freeze({ kind: "Rejected", input, rejection })]);
    if (draining) return EMPTY;
    draining = true;
    const transitions = [];
    try {
      while (queue.length > 0) transitions.push(step(queue.shift()));
    } finally {
      draining = false;
    }
    return freeze(transitions);
  }

  return freeze({
    id,
    status: () => status,
    snapshot: () => snapshot,
    log: () => freeze([...log]),
    steps: () => steps,
    submit,
    activate: command => submit(freeze({ kind: "Activate", command })),
    complete: (target, completion) => submit(freeze({ kind: "Complete", id: target, completion })),
    stop: () => submit(freeze({ kind: "Stop" })),
    replay(records) {
      let next = initial;
      for (const record of records) next = evolve(next, record);
      return next;
    },
    async idle() {
      while (inflight.size > 0) await Promise.allSettled([...inflight]);
    },
    dispose() {
      if (status === DISPOSED) return;
      status = DISPOSED;
      queue.length = 0;
    },
  });
}
