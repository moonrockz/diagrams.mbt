# Decisions and execution sessions

`moonrockz/diagrams/decision` folds consumer state from decisions and events,
and offers a small bounded execution session. It has no renderer, theme, UI or
I/O dependency. Diagram structure never implies execution: observing an
element is not activating it, and guard or action text stays data unless your
own policy interprets it.

## Decide and evolve

A `Decider[C, E, S]` holds an initial state and two pure functions that you
supply: `decide(command, state)` returns ordered events and
`evolve(state, event)` returns the next state. Command, event and state are
your own types.

| Call | Result |
| --- | --- |
| `Decider::new(initial, decide, evolve)` | A decider |
| `Decider::with_context(initial, decide, evolve, context=x)` | `decide(command, state, x)` reads an immutable explicit context |
| `Decider::compose(initial, policies, evolve)` | Policies decide in registration order; each sees the state after the events of the policies before it |
| `decider.handle(state, command)` | One decision and its fold: `Decision { events, state }` |
| `decider.fold(state, commands)` | Every command in order |
| `decider.replay(state, events)` | Folds events only; no decision runs |
| `decider.observe(state, observation, adapt)` | Adapts one observation to an optional command |
| `decider.fold_observations(state, observations, adapt)` | Analysis over structural observations, without a visual tree |

Equal initial state, context, commands and pure functions give equal events and
state. A context is an input, so do not read a clock, a random source or the
current theme inside `decide`. Composition is sequential; there is no parallel
merge of decisions.

For analysis, map `@observation.Observation` values to commands and fold the
findings. `tree.fold(initial, (state, o) => (decider.observe(state, o, adapt).state, Continue))`
uses the resumable traversal directly. Nothing is rendered and no color is chosen.

## Run a session

`Session::new(decider, actions?, progression?, dispatcher?, limits~, label~)`
accepts only explicit inputs:

- `Activate(command)` records `Activated`, the consumer's events as `Emitted`,
  and one `Requested` record for each action that the registered `actions`
  policy returns for that activation.
- `Complete(request_id, Succeeded(value) | Failed(failure))` records `Completed`
  and the consumer's events for `Success` or `Failure`.
- `Stop` records `Stopped`.

The consumer decider receives a `Signal[C, A, R]`: `Activation`, `Success` or
`Failure`. Session state (`Snapshot`) holds the consumer state, pending requests
and the stopped flag. It never holds view state; derive a projection from it
separately. `session.replay(records)` rebuilds the snapshot from the log without
calling a decision, policy or handler.

Request identities are session-local: ordinals count from 0, and each identity
belongs to its session. The session rejects, without a transition or a new
request:

| Input | Rejection |
| --- | --- |
| Completion of an already completed request | `Duplicate` |
| Completion with another session's request identity | `Foreign` |
| Any input after `Stop` or after a limit was exhausted | `Closed` |
| Input that would exceed a limit | `LimitReached(limit)` |

The JavaScript session also reports `Unknown` for an identity that its session
never issued, because JavaScript identities are plain data.

### The default policy waits

The default progression policy, `wait_for_input`, requests nothing. After an
activation the session records the request and waits for a completion. A
caller-defined `progression(state, records)` may return further activations;
each one is a progression step.

The following block is the body of the test "guide: the default policy waits
for explicit completion" in `pkgs/diagrams/decision/session_test.mbt`:

```moonbit
let decider : @decision.Decider[
  @decision.Signal[String, String, Int32],
  String,
  Array[String],
] = @decision.Decider::new(
  [],
  (signal, _) => {
    match signal {
      Activation(task) => ["started \{task}"]
      Success(request, code) => ["\{request.action} exited \{code}"]
      Failure(request, _) => ["\{request.action} failed"]
    }
  },
  (log, line) => [..log, line],
)
let session = @decision.Session::new(decider, actions=(task, _) => {
  ["run \{task}"]
})
guard session.activate("build") is [Applied(_, [_, _, Requested(request)])] else {
  fail("no request")
}
// Nothing progresses: the caller performs the action and reports back.
assert_eq(session.snapshot().pending.length(), 1)
ignore(session.complete(request.id, Succeeded(0)))
assert_eq(session.snapshot().state, ["started build", "run build exited 0"])
// A second completion of the same request is rejected without a transition.
guard session.complete(request.id, Succeeded(0))
  is [Rejected(_, Duplicate(_))] else {
  fail("duplicate completion accepted")
}
assert_true(
  session.replay(session.log().iter().to_array()) == session.snapshot(),
)
```

### Dispatch actions

A `Dispatcher::new(route, handlers)` invokes only the handlers you register,
keyed by `route(action)`. After a transition is committed, the session
dispatches its requests in order and queues the reply as a correlated
completion:

- `Done(value)` becomes `Succeeded(value)`.
- `Deferred` leaves the request pending; complete it later with
  `session.complete`.
- A raising handler becomes `Failed(HandlerFailed(message))`.
- A route without a handler becomes `Failed(MissingHandler(route))`, which is
  distinct from a handler failure.

Without a dispatcher, the caller completes every request.

### Ordering and limits

Inputs are processed one at a time in submission order. Each input finishes its
decision and its event fold before the next one starts. A handler that submits
input during dispatch only queues it behind the current transition; that
reentrant `submit` returns no transitions, and the outer call reports them.

`Limits::new(queued~, events~, steps~)` bounds waiting inputs (default 1024),
the records of the session (100,000) and progression steps (10,000). Exhausting
a limit rejects the input that crossed it, stops all further dispatch and sets
`status()` to `Exhausted(Queue | Events | Steps)`. A cyclic progression policy
therefore ends with `Exhausted(Steps)` instead of running forever.

## Effect-delivery limits

The session is a starter, not a workflow engine:

- **No exactly-once delivery.** A handler runs at most once per request in one
  live session, but a host failure can lose a dispatched request or its
  completion. Replay never re-runs handlers. Make handlers idempotent if a host
  repeats work after a failure.
- **No retry.** A failure is recorded once as a correlated completion. Retry
  is a caller decision, for example a new activation.
- **No cancellation.** `stop` halts new dispatch and rejects later input,
  including late completion. It does not cancel, roll back or undo an action
  that was already dispatched; such a request stays in `snapshot().pending`.
- **No hidden progression.** Nothing advances along diagram edges, BPMN
  gateways or state history unless your progression policy says so.

## JavaScript

The npm package exposes the same session as `createSession({ decider, actions,
progression, dispatcher, limits, label })` from `@moonrockz/diagrams/mermaid`,
with types under the `Decision` namespace. JavaScript handlers return a value or
a Promise. Promise results enter the queue in settlement order, after the
current transition; a thrown error or rejection becomes a `HandlerFailed`
completion that keeps the original error. `idle()` waits for outstanding
handler Promises and `dispose()` is idempotent: later input is rejected as
`Closed` and late results are dropped. See
`apps/npm/tests/consumer/examples/decision-session.ts`.

## Verify the examples

| Contract | Executable coverage |
| --- | --- |
| Analysis, determinism, context, composition, replay | `pkgs/diagrams/decision/decision_test.mbt` |
| Activation, dispatch, rejection, reentrancy, limits, stop, replay | `pkgs/diagrams/decision/session_test.mbt` |
| JavaScript session on both entry points | `apps/npm/tests/decision.test.mjs` |
| Strict TypeScript consumer | `apps/npm/tests/consumer/examples/decision-session.ts` |
