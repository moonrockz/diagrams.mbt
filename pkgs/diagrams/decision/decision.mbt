///|
/// Consumer-owned pure functions. Context can be part of a command or captured
/// immutably by the functions; effects belong outside this value.
pub struct Decider[C, E, S] {
  initial : S
  priv decide : (C, S) -> Array[E]
  priv evolve : (S, E) -> S
}

///|
pub fn[C, E, S] Decider::new(
  initial : S,
  decide : (C, S) -> Array[E],
  evolve : (S, E) -> S,
) -> Decider[C, E, S] {
  { initial, decide, evolve, }
}

///|
pub struct Decision[E, S] {
  events : ReadOnlyArray[E]
  state : S
}

///|
pub fn[C, E, S] Decider::replay(
  self : Decider[C, E, S],
  state : S,
  events : ArrayView[E],
) -> S {
  let mut next = state
  for event in events {
    next = (self.evolve)(next, event)
  }
  next
}

///|
pub fn[C, E, S] Decider::handle(
  self : Decider[C, E, S],
  state : S,
  command : C,
) -> Decision[E, S] {
  let events = (self.decide)(command, state)
  {
    events: ReadOnlyArray::from_array(events),
    state: self.replay(state, events),
  }
}
