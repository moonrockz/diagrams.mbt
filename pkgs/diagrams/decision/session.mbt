///|
/// The identity of one session. Two sessions never share an identity, even
/// with equal labels, so a request identity can never be completed by another
/// session.
priv struct Owner {
  label : String
}

///|
pub struct SessionId {
  priv owner : Owner
}

///|
/// The caller's label. It is informative; identity checks use the session.
pub fn SessionId::label(self : SessionId) -> String {
  self.owner.label
}

///|
/// True when both identities name the same session.
pub fn SessionId::same(self : SessionId, other : SessionId) -> Bool {
  physical_equal(self.owner, other.owner)
}

///|
pub impl Eq for SessionId with fn equal(self, other) {
  self.same(other)
}

///|
/// A session-local request identity. Ordinals count requests from 0 in the
/// order the session issues them; the session part rejects foreign completion.
pub struct RequestId {
  priv session : SessionId
  ordinal : Int32
}

///|
pub fn RequestId::session(self : RequestId) -> SessionId {
  self.session
}

///|
pub fn RequestId::ordinal(self : RequestId) -> Int32 {
  self.ordinal
}

///|
pub impl Eq for RequestId with fn equal(self, other) {
  self.session.same(other.session) && self.ordinal == other.ordinal
}

///|
/// One action request. `action` is consumer data; the session never
/// interprets it, so guard or action text stays inert.
#derive(Eq)
pub struct Request[A] {
  id : RequestId
  action : A
}

///|
pub extend Request with Eq::{equal, not_equal}

///|
/// Why an action failed. A missing handler and a failing handler are distinct.
#derive(Eq, Debug)
pub(all) enum Failure {
  /// No handler is registered for this route.
  MissingHandler(String)
  /// The handler raised; the message is the error's text.
  HandlerFailed(String)
}

///|
pub extend Failure with Eq::{equal, not_equal}

///|
pub extend Failure with @debug.Debug::{to_repr}

///|
#derive(Eq)
pub(all) enum Completion[R] {
  Succeeded(R)
  Failed(Failure)
}

///|
pub extend Completion with Eq::{equal, not_equal}

///|
/// Explicit inputs. Activation and completion come from the caller, the host
/// dispatcher or a caller progression policy; nothing activates implicitly.
#derive(Eq)
pub(all) enum Input[C, R] {
  Activate(C)
  Complete(RequestId, Completion[R])
  Stop
}

///|
pub extend Input with Eq::{equal, not_equal}

///|
/// What the consumer decider receives for an accepted input.
#derive(Eq)
pub(all) enum Signal[C, A, R] {
  Activation(C)
  Success(Request[A], R)
  Failure(Request[A], Failure)
}

///|
pub extend Signal with Eq::{equal, not_equal}

///|
/// The ordered records of one session: activation, the consumer's events,
/// action requests, correlated completion and stop. Replaying them folds
/// state only.
#derive(Eq)
pub(all) enum Record[C, E, A, R] {
  Activated(C)
  Emitted(E)
  Requested(Request[A])
  Completed(Request[A], Completion[R])
  Stopped
}

///|
pub extend Record with Eq::{equal, not_equal}

///|
#derive(Eq, Debug)
pub(all) enum Limit {
  Queue
  Events
  Steps
}

///|
pub extend Limit with Eq::{equal, not_equal}

///|
pub extend Limit with @debug.Debug::{to_repr}

///|
/// Why an input caused no state transition and no action request.
#derive(Eq)
pub(all) enum Rejection {
  /// The session is stopped or a limit was exhausted.
  Closed
  /// The request was already completed.
  Duplicate(RequestId)
  /// The request belongs to another session.
  Foreign(RequestId)
  /// Accepting the input would exceed a limit; the session is now exhausted.
  LimitReached(Limit)
}

///|
pub extend Rejection with Eq::{equal, not_equal}

///|
#derive(Eq, Debug)
pub(all) enum Status {
  Open
  Stopped
  Exhausted(Limit)
}

///|
pub extend Status with Eq::{equal, not_equal}

///|
pub extend Status with @debug.Debug::{to_repr}

///|
/// The result of processing one input, in processing order.
#derive(Eq)
pub(all) enum Transition[C, E, A, R] {
  Applied(Input[C, R], ReadOnlyArray[Record[C, E, A, R]])
  Rejected(Input[C, R], Rejection)
}

///|
pub extend Transition with Eq::{equal, not_equal}

///|
/// Session state. It holds the consumer state and the protocol state only;
/// view state belongs to a projection and is never stored here.
#derive(Eq)
pub struct Snapshot[S, A] {
  session : SessionId
  state : S
  pending : ReadOnlyArray[Request[A]]
  issued : Int32
  stopped : Bool
}

///|
pub extend Snapshot with Eq::{equal, not_equal}

///|
/// `queued` bounds waiting inputs, `events` the records of the session and
/// `steps` the activations a progression policy may request.
pub struct Limits {
  queued : Int32
  events : Int32
  steps : Int32
}

///|
pub fn Limits::new(
  queued~ : Int32 = 1024,
  events~ : Int32 = 100000,
  steps~ : Int32 = 10000,
) -> Limits {
  { queued, events, steps, }
}

///|
/// A handler's reply: a value now, or `Deferred` when the host completes the
/// request later with `Session::complete`.
pub(all) enum Reply[R] {
  Done(R)
  Deferred
}

///|
/// Invokes only the handlers the caller registered. A route without a handler
/// gives `MissingHandler`; a raising handler gives `HandlerFailed`. There is
/// no retry and no exactly-once delivery.
pub struct Dispatcher[A, R] {
  priv route : (A) -> String
  priv handlers : Map[String, (Request[A]) -> Reply[R] raise]
}

///|
pub fn[A, R] Dispatcher::new(
  route : (A) -> String,
  handlers : ArrayView[(String, (Request[A]) -> Reply[R] raise)],
) -> Dispatcher[A, R] {
  let table = Map([])
  for entry in handlers {
    table[entry.0] = entry.1
  }
  { route, handlers: table, }
}

///|
/// Invoke the handler for `request` once. `None` means the reply is deferred.
pub fn[A, R] Dispatcher::dispatch(
  self : Dispatcher[A, R],
  request : Request[A],
) -> Completion[R]? {
  let route = (self.route)(request.action)
  guard self.handlers.get(route) is Some(handler) else {
    Some(Failed(MissingHandler(route)))
  }
  try handler(request) catch {
    error => Some(Failed(HandlerFailed(error.to_string())))
  } noraise {
    Done(value) => Some(Succeeded(value))
    Deferred => None
  }
}

///|
/// The default progression policy: request no activation and wait for caller
/// input.
pub fn[S, C, E, A, R] wait_for_input(
  _state : S,
  _records : ReadOnlyArray[Record[C, E, A, R]],
) -> Array[C] {
  []
}

///|
/// A bounded execution session. Inputs are processed one at a time in
/// submission order: each finishes its decision and evolution before the next
/// starts. Requests are dispatched after their transition is committed.
pub struct Session[C, E, S, A, R] {
  priv decider : Decider[Signal[C, A, R], E, S]
  priv actions : (C, S) -> Array[A]
  priv progression : (S, ReadOnlyArray[Record[C, E, A, R]]) -> Array[C]
  priv dispatcher : Dispatcher[A, R]?
  priv limits : Limits
  priv initial : Snapshot[S, A]
  priv mut snapshot : Snapshot[S, A]
  priv log : Array[Record[C, E, A, R]]
  priv queue : @deque.Deque[Input[C, R]]
  priv mut draining : Bool
  priv mut status : Status
  priv mut steps : Int32
}

///|
/// `actions` is the registered action policy: it turns an activation into
/// action requests, given the consumer state after the activation's events.
/// `progression` chooses further activations after each transition; the
/// default `wait_for_input` waits for the caller. Without a `dispatcher`, the
/// caller completes pending requests itself.
pub fn[C, E, S, A, R] Session::new(
  decider : Decider[Signal[C, A, R], E, S],
  actions? : (C, S) -> Array[A],
  progression? : (S, ReadOnlyArray[Record[C, E, A, R]]) -> Array[C],
  dispatcher? : Dispatcher[A, R],
  limits~ : Limits = Limits::new(),
  label~ : String = "session",
) -> Session[C, E, S, A, R] {
  let initial = {
    session: { owner: { label, }, },
    state: decider.initial,
    pending: ReadOnlyArray::from_array([]),
    issued: 0,
    stopped: false,
  }
  {
    decider,
    actions: actions.unwrap_or((_, _) => []),
    progression: progression.unwrap_or(wait_for_input),
    dispatcher,
    limits,
    initial,
    snapshot: initial,
    log: [],
    queue: @deque.Deque([]),
    draining: false,
    status: Open,
    steps: 0,
  }
}

///|
pub fn[C, E, S, A, R] Session::id(self : Session[C, E, S, A, R]) -> SessionId {
  self.initial.session
}

///|
pub fn[C, E, S, A, R] Session::status(self : Session[C, E, S, A, R]) -> Status {
  self.status
}

///|
pub fn[C, E, S, A, R] Session::snapshot(
  self : Session[C, E, S, A, R],
) -> Snapshot[S, A] {
  self.snapshot
}

///|
/// Every accepted record, in order.
pub fn[C, E, S, A, R] Session::log(
  self : Session[C, E, S, A, R],
) -> ReadOnlyArray[Record[C, E, A, R]] {
  ReadOnlyArray::from_array(self.log.copy())
}

///|
/// Progression steps taken so far.
pub fn[C, E, S, A, R] Session::steps(self : Session[C, E, S, A, R]) -> Int32 {
  self.steps
}

///|
fn[C, E, S, A, R] evolve_snapshot(
  decider : Decider[Signal[C, A, R], E, S],
  snapshot : Snapshot[S, A],
  record : Record[C, E, A, R],
) -> Snapshot[S, A] {
  match record {
    Activated(_) => snapshot
    Emitted(event) =>
      { ..snapshot, state: (decider.evolve)(snapshot.state, event), }
    Requested(request) =>
      {
        ..snapshot,
        pending: ReadOnlyArray::from_array(
          snapshot.pending.iter().to_array()..push(request),
        ),
        issued: snapshot.issued + 1,
      }
    Completed(request, _) =>
      {
        ..snapshot,
        pending: ReadOnlyArray::from_array(
          snapshot.pending
          .iter()
          .filter(p => p.id.ordinal != request.id.ordinal)
          .to_array(),
        ),
      }
    Stopped => { ..snapshot, stopped: true, }
  }
}

///|
/// Rebuild session state from `records`, starting at this session's initial
/// state. Replay folds records only: it calls no decision function, action
/// policy, progression policy or handler.
pub fn[C, E, S, A, R] Session::replay(
  self : Session[C, E, S, A, R],
  records : ArrayView[Record[C, E, A, R]],
) -> Snapshot[S, A] {
  let mut next = self.initial
  for record in records {
    next = evolve_snapshot(self.decider, next, record)
  }
  next
}

///|
fn[C, E, S, A, R] Session::decide(
  self : Session[C, E, S, A, R],
  input : Input[C, R],
) -> Result[Array[Record[C, E, A, R]], Rejection] {
  let snapshot = self.snapshot
  match input {
    Stop => Ok([Stopped])
    Activate(command) => {
      let decision = self.decider.handle(snapshot.state, Activation(command))
      let records : Array[Record[C, E, A, R]] = [Activated(command)]
      for event in decision.events {
        records.push(Emitted(event))
      }
      for i, action in (self.actions)(command, decision.state) {
        records.push(
          Requested({
            id: { session: snapshot.session, ordinal: snapshot.issued + i, },
            action,
          }),
        )
      }
      Ok(records)
    }
    Complete(id, completion) => {
      if !id.session.same(snapshot.session) {
        return Err(Foreign(id))
      }
      guard snapshot.pending.iter().find_first(p => p.id.ordinal == id.ordinal)
        is Some(request) else {
        Err(Duplicate(id))
      }
      let signal = match completion {
        Succeeded(value) => Success(request, value)
        Failed(failure) => Failure(request, failure)
      }
      let records : Array[Record[C, E, A, R]] = [Completed(request, completion)]
      for event in self.decider.handle(snapshot.state, signal).events {
        records.push(Emitted(event))
      }
      Ok(records)
    }
  }
}

///|
fn[C, E, S, A, R] Session::enqueue(
  self : Session[C, E, S, A, R],
  input : Input[C, R],
) -> Rejection? {
  if self.status != Open {
    Some(Closed)
  } else if self.queue.length() >= self.limits.queued {
    self.status = Exhausted(Queue)
    Some(LimitReached(Queue))
  } else {
    self.queue.push_back(input)
    None
  }
}

///|
fn[C, E, S, A, R] Session::step(
  self : Session[C, E, S, A, R],
  input : Input[C, R],
) -> Transition[C, E, A, R] {
  if self.status != Open {
    return Rejected(input, Closed)
  }
  let records = match self.decide(input) {
    Err(rejection) => return Rejected(input, rejection)
    Ok(records) => records
  }
  if self.log.length() + records.length() > self.limits.events {
    self.status = Exhausted(Events)
    return Rejected(input, LimitReached(Events))
  }
  let mut next = self.snapshot
  for record in records {
    next = evolve_snapshot(self.decider, next, record)
  }
  self.snapshot = next
  self.log.append(records)
  if next.stopped {
    self.status = Stopped
  }
  let committed = ReadOnlyArray::from_array(records)
  // The transition is committed; dispatch its requests in order. Input that a
  // handler submits meanwhile waits in the queue behind this transition.
  for record in records {
    if self.status == Open &&
      record is Requested(request) &&
      self.dispatcher is Some(dispatcher) &&
      dispatcher.dispatch(request) is Some(completion) {
      ignore(self.enqueue(Complete(request.id, completion)))
    }
  }
  if self.status == Open {
    for command in (self.progression)(self.snapshot.state, committed) {
      if self.status != Open {
        break
      }
      if self.steps >= self.limits.steps {
        self.status = Exhausted(Steps)
        break
      }
      self.steps += 1
      ignore(self.enqueue(Activate(command)))
    }
  }
  Applied(input, committed)
}

///|
/// Submit one input. Outside dispatch, the session processes it and every
/// input queued behind it, and returns their transitions in order. During
/// dispatch (a reentrant call from a handler) the input is queued behind the
/// current transition and the result is empty; the outer call reports it.
/// A closed or exhausted session rejects the input without a transition.
pub fn[C, E, S, A, R] Session::submit(
  self : Session[C, E, S, A, R],
  input : Input[C, R],
) -> ReadOnlyArray[Transition[C, E, A, R]] {
  if self.enqueue(input) is Some(rejection) {
    return ReadOnlyArray::from_array([Rejected(input, rejection)])
  }
  if self.draining {
    return ReadOnlyArray::from_array([])
  }
  self.draining = true
  let transitions = []
  while self.queue.pop_front() is Some(next) {
    transitions.push(self.step(next))
  }
  self.draining = false
  ReadOnlyArray::from_array(transitions)
}

///|
pub fn[C, E, S, A, R] Session::activate(
  self : Session[C, E, S, A, R],
  command : C,
) -> ReadOnlyArray[Transition[C, E, A, R]] {
  self.submit(Activate(command))
}

///|
pub fn[C, E, S, A, R] Session::complete(
  self : Session[C, E, S, A, R],
  id : RequestId,
  completion : Completion[R],
) -> ReadOnlyArray[Transition[C, E, A, R]] {
  self.submit(Complete(id, completion))
}

///|
/// Stop the session. It dispatches nothing more and rejects later input,
/// including late completion. Stopping does not cancel or undo an action that
/// was already dispatched; such a request stays pending in the snapshot.
pub fn[C, E, S, A, R] Session::stop(
  self : Session[C, E, S, A, R],
) -> ReadOnlyArray[Transition[C, E, A, R]] {
  self.submit(Stop)
}
