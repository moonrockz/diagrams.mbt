///|
enum Command {
  Activate
  Complete
}

///|
enum Event {
  Activated
  ActionRequested
  Completed
}

///|
test "activation decisions and replay leave effects at the caller boundary" {
  let mut decisions = 0
  let decider = @decision.Decider::new(
    0,
    (command, state) => {
      decisions += 1
      match (command, state) {
        (Activate, 0) => [Activated, ActionRequested]
        (Complete, 1) => [Completed]
        _ => []
      }
    },
    (state, event) => {
      match event {
        Activated => 1
        Completed => 2
        ActionRequested => state
      }
    },
  )
  let activated = decider.handle(decider.initial, Activate)
  let mut calls = 0
  // The recording handler runs only for live requests, outside handle and replay.
  for event in activated.events {
    if event is ActionRequested {
      calls += 1
    }
  }
  let completed = decider.handle(activated.state, Complete)
  let events = activated.events
    .iter()
    .concat(completed.events.iter())
    .to_array()
  assert_eq(decider.replay(decider.initial, events), completed.state)
  assert_eq(completed.state, 2)
  assert_eq(decisions, 2)
  assert_eq(calls, 1)
  assert_eq(decider.handle(completed.state, Complete).events.length(), 0)
}
