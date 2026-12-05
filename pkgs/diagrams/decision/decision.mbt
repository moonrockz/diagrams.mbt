///|
/// Consumer-owned pure functions: `decide(command, state)` gives ordered events
/// and `evolve(state, event)` folds one event. Explicit context is captured
/// immutably by `Decider::with_context`; effects belong outside this value.
pub struct Decider[C, E, S] {
  initial : S
  priv run : (C, S) -> (Array[E], S)
  priv evolve : (S, E) -> S
}

///|
fn[E, S] fold_events(
  evolve : (S, E) -> S,
  state : S,
  events : ArrayView[E],
) -> S {
  let mut next = state
  for event in events {
    next = evolve(next, event)
  }
  next
}

///|
pub fn[C, E, S] Decider::new(
  initial : S,
  decide : (C, S) -> Array[E],
  evolve : (S, E) -> S,
) -> Decider[C, E, S] {
  {
    initial,
    run: (command, state) => {
      let events = decide(command, state)
      (events, fold_events(evolve, state, events))
    },
    evolve,
  }
}

///|
/// A decider whose decision also reads an immutable `context`, for example a
/// configuration or a policy table. The context is an explicit input: equal
/// initial state, context and commands give equal events and state. Do not
/// read clocks, random sources or the current theme inside `decide`.
pub fn[C, E, S, X] Decider::with_context(
  initial : S,
  decide : (C, S, X) -> Array[E],
  evolve : (S, E) -> S,
  context~ : X,
) -> Decider[C, E, S] {
  Decider::new(
    initial,
    (command, state) => decide(command, state, context),
    evolve,
  )
}

///|
/// Combine decision policies in registration order over one shared state. Each
/// policy decides against the state that results from the ordered events of
/// the policies before it; its events evolve that state before the next policy
/// runs. The combined events keep that order. There is no parallel merge.
pub fn[C, E, S] Decider::compose(
  initial : S,
  policies : ArrayView[(C, S) -> Array[E]],
  evolve : (S, E) -> S,
) -> Decider[C, E, S] {
  let policies = policies.to_owned()
  {
    initial,
    run: (command, state) => {
      let events = []
      let mut next = state
      for policy in policies {
        let decided = policy(command, next)
        next = fold_events(evolve, next, decided)
        events.append(decided)
      }
      (events, next)
    },
    evolve,
  }
}

///|
pub struct Decision[E, S] {
  events : ReadOnlyArray[E]
  state : S
}

///|
/// Fold recorded events in order. Replay never calls a decision function and
/// never performs an action.
pub fn[C, E, S] Decider::replay(
  self : Decider[C, E, S],
  state : S,
  events : ArrayView[E],
) -> S {
  fold_events(self.evolve, state, events)
}

///|
/// Decide once for `command`, then evolve `state` by the ordered events.
pub fn[C, E, S] Decider::handle(
  self : Decider[C, E, S],
  state : S,
  command : C,
) -> Decision[E, S] {
  let (events, next) = (self.run)(command, state)
  { events: ReadOnlyArray::from_array(events), state: next, }
}

///|
/// Handle `commands` in order. Each command decides against the state left by
/// the previous one; the result holds every event in order and the final state.
pub fn[C, E, S] Decider::fold(
  self : Decider[C, E, S],
  state : S,
  commands : ArrayView[C],
) -> Decision[E, S] {
  let events = []
  let mut next = state
  for command in commands {
    let (decided, evolved) = (self.run)(command, next)
    events.append(decided)
    next = evolved
  }
  { events: ReadOnlyArray::from_array(events), state: next, }
}

///|
/// Adapt one structural observation, for example a
/// `@observation.Observation`, to an optional command and handle it. An
/// observation without a command leaves the state unchanged. Observing is not
/// activation: no action runs and nothing is rendered.
pub fn[C, E, S, O] Decider::observe(
  self : Decider[C, E, S],
  state : S,
  observation : O,
  adapt : (O) -> C?,
) -> Decision[E, S] {
  match adapt(observation) {
    Some(command) => self.handle(state, command)
    None => { events: ReadOnlyArray::from_array([]), state, }
  }
}

///|
/// Fold a sequence of observations through `adapt` and the decider, in order.
/// Use it for analysis that needs no visual tree, rendering decision or color.
pub fn[C, E, S, O] Decider::fold_observations(
  self : Decider[C, E, S],
  state : S,
  observations : Iter[O],
  adapt : (O) -> C?,
) -> Decision[E, S] {
  let events = []
  let mut next = state
  for observation in observations {
    if adapt(observation) is Some(command) {
      let (decided, evolved) = (self.run)(command, next)
      events.append(decided)
      next = evolved
    }
  }
  { events: ReadOnlyArray::from_array(events), state: next, }
}
