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

///|
/// A consumer's own analysis vocabulary: no library type is involved.
#derive(Eq, Debug)
enum Finding {
  Task(String)
  SelfLoop(String)
}

///|
#derive(Eq, Debug)
enum Analyze {
  SeeNode(String)
  SeeConnection(String, String, String)
}

///|
#derive(Eq, Debug)
struct Report {
  tasks : Int32
  loops : Array[String]
}

///|
fn analysis() -> @decision.Decider[Analyze, Finding, Report] {
  @decision.Decider::new(
    { tasks: 0, loops: [], },
    (command, _) => {
      match command {
        SeeNode(id) => [Task(id)]
        SeeConnection(id, source, target) =>
          if source == target {
            [SelfLoop(id)]
          } else {
            []
          }
      }
    },
    (report, finding) => {
      match finding {
        Task(_) => { ..report, tasks: report.tasks + 1, }
        SelfLoop(id) => { ..report, loops: [..report.loops, id], }
      }
    },
  )
}

///|
fn visit(observation : @observation.Observation) -> Analyze? {
  guard observation.phase == Enter else { None }
  match observation.element {
    Flowchart(Node(node)) => Some(SeeNode(node.id))
    Flowchart(Connection(edge)) =>
      Some(SeeConnection(edge.id, edge.source, edge.target))
    _ => None
  }
}

///|
fn chart() -> @observation.Tree {
  @observation.Tree::flowchart(
    @flowchart.Flowchart::new(
      "analysis",
      [
        @flowchart.Node::new("a"),
        @flowchart.Node::new("b", label="eval(\"rm -rf /\")"),
      ],
      [
        @flowchart.Connection::new("ab", "a", "b"),
        @flowchart.Connection::new("bb", "b", "b"),
      ],
    ),
  ).unwrap()
}

///|
test "analysis without rendering folds visits into consumer state" {
  let tree = chart()
  let observations = []
  assert_eq(
    tree.walk(observation => {
      observations.push(observation)
      Continue
    }),
    Completed,
  )
  let decider = analysis()
  let folded = decider.fold_observations(
    decider.initial,
    observations.iter(),
    visit,
  )
  assert_eq(folded.events.iter().to_array(), [
    Task("a"),
    Task("b"),
    SelfLoop("bb"),
  ])
  assert_eq(folded.state, { tasks: 2, loops: ["bb"], })
  // The same adapter plugs into the observation fold one step at a time.
  let (report, outcome) = tree.fold(decider.initial, (report, observation) => {
    (decider.observe(report, observation, visit).state, Continue)
  })
  assert_eq(outcome, Completed)
  assert_eq(report, folded.state)
}

///|
test "equal inputs give equal events and state" {
  let commands = [SeeNode("a"), SeeConnection("x", "a", "a"), SeeNode("b")]
  let first = analysis().fold(analysis().initial, commands)
  let second = analysis().fold(analysis().initial, commands)
  assert_eq(first.events.iter().to_array(), second.events.iter().to_array())
  assert_eq(first.state, second.state)
  assert_eq(first.events.iter().to_array(), [
    Task("a"),
    SelfLoop("x"),
    Task("b"),
  ])
  // Folding commands equals handling them one by one.
  let decider = analysis()
  let mut state = decider.initial
  for command in commands {
    state = decider.handle(state, command).state
  }
  assert_eq(state, first.state)
}

///|
test "explicit context is an immutable decision input" {
  let decide = (command : Analyze, _ : Report, minimum : Int32) => {
    match command {
      SeeNode(id) => if id.length() >= minimum { [Task(id)] } else { [] }
      SeeConnection(_, _, _) => []
    }
  }
  let evolve = (report : Report, finding : Finding) => {
    match finding {
      Task(_) => { ..report, tasks: report.tasks + 1, }
      SelfLoop(_) => report
    }
  }
  let initial = { tasks: 0, loops: [], }
  let strict = @decision.Decider::with_context(
    initial,
    decide,
    evolve,
    context=3,
  )
  let lenient = @decision.Decider::with_context(
    initial,
    decide,
    evolve,
    context=1,
  )
  let commands = [SeeNode("ab"), SeeNode("abc")]
  assert_eq(strict.fold(initial, commands).state.tasks, 1)
  assert_eq(lenient.fold(initial, commands).state.tasks, 2)
  assert_eq(
    strict.fold(initial, commands).events.iter().to_array(),
    strict.fold(initial, commands).events.iter().to_array(),
  )
}

///|
test "composed policies decide in registration order over evolved state" {
  let seen = []
  let first = (command : Int32, state : Array[String]) => {
    seen.push(("first", state.length()))
    ["first:\{command}", "first-again"]
  }
  let second = (command : Int32, state : Array[String]) => {
    seen.push(("second", state.length()))
    // The second policy sees both events of the first policy.
    if state.contains("first-again") {
      ["second:\{command}"]
    } else {
      []
    }
  }
  let decider = @decision.Decider::compose([], [first, second], (state, event) => {
    [..state, event]
  })
  let decision = decider.handle(decider.initial, 7)
  assert_eq(decision.events.iter().to_array(), [
    "first:7", "first-again", "second:7",
  ])
  assert_eq(decision.state, ["first:7", "first-again", "second:7"])
  assert_eq(seen, [("first", 0), ("second", 2)])
  assert_eq(
    decider.replay(decider.initial, decision.events.iter().to_array()),
    decision.state,
  )
}

///|
test "replay folds events without calling decide" {
  let mut decisions = 0
  let decider = @decision.Decider::new(
    0,
    (command : Int32, _ : Int32) => {
      decisions += 1
      [command, command]
    },
    (state, event) => state + event,
  )
  let decision = decider.fold(decider.initial, [1, 2, 3])
  assert_eq(decisions, 3)
  assert_eq(decision.state, 12)
  assert_eq(
    decider.replay(decider.initial, decision.events.iter().to_array()),
    12,
  )
  assert_eq(decisions, 3)
}
