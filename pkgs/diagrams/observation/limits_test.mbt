///|
test "duplicate identifiers keep distinct handles; ambiguous parents fail" {
  let view = @flowchart.Flowchart::new(
    "f",
    [
      @flowchart.Node::new("same", label="first"),
      @flowchart.Node::new("same", label="second"),
    ],
    [],
  )
  let tree = @observation.Tree::flowchart(view).unwrap()
  let found = tree.find("same")
  assert_eq(found.length(), 2)
  let first = tree.handle(found[0]).unwrap()
  let second = tree.handle(found[1]).unwrap()
  assert_false(first.same(second))
  guard tree.resolve(first) is Some(Flowchart(Node(a))) &&
    tree.resolve(second) is Some(Flowchart(Node(b))) else {
    fail("expected nodes")
  }
  assert_eq((a.label, b.label), ("first", "second"))
  // A repeated container is harmless until a child names it.
  let groups = [@flowchart.Group::new("g"), @flowchart.Group::new("g")]
  assert_true(
    @observation.Tree::flowchart(
      @flowchart.Flowchart::new("f", [@flowchart.Node::new("n")], [], groups~),
    )
    is Ok(_),
  )
  assert_true(
    @observation.Tree::flowchart(
      @flowchart.Flowchart::new(
        "f",
        [@flowchart.Node::new("n", groups=["g"])],
        [],
        groups~,
      ),
    )
    is Err("ambiguous-group"),
  )
}

///|
test "handles from another revision are rejected, not matched by text" {
  let view = @flowchart.Flowchart::new("f", [@flowchart.Node::new("a")], [])
  let a = @observation.Tree::flowchart(view, revision=1).unwrap()
  let b = @observation.Tree::flowchart(view, revision=1).unwrap()
  let handle = a.handle(1).unwrap()
  assert_true(a.lookup(handle) is Ok(Flowchart(Node(_))))
  assert_eq(b.lookup(handle), Err(RevisionMismatch))
  assert_eq(b.resolve(handle), None)
  assert_false(b.owns(handle))
  assert_true(a.handle(9) is None)
  assert_eq(b.revision_label(), 1)
}

///|
test "10,000 nested groups and frames index and walk without recursion" {
  let depth = 10000
  let groups = Array::makei(depth, i => {
    if i == 0 {
      @flowchart.Group::new("g0")
    } else {
      @flowchart.Group::new("g\{i}", parent="g\{i - 1}")
    }
  })
  let view = @flowchart.Flowchart::new(
    "deep",
    [@flowchart.Node::new("leaf", groups=["g\{depth - 1}"])],
    [],
    groups~,
  )
  let tree = @observation.Tree::flowchart(view).unwrap()
  assert_eq(tree.depth(), depth + 2)
  let mut deepest = 0
  assert_eq(
    tree.walk(event => {
      if event.path.length() > deepest {
        deepest = event.path.length()
      }
      Continue
    }),
    Completed,
  )
  assert_eq(deepest, depth + 2)
  assert_true(
    @observation.Tree::flowchart(
      view,
      limits=@observation.IndexLimits::new(depth=100),
    )
    is Err("depth-limit"),
  )
  let mut events : Array[@sequence.Event] = [Activate("a")]
  for _ in 0..<depth {
    events = [Frame(@sequence.Frame::new(Loop, @sequence.Section::new(events)))]
  }
  let sequence = @observation.Tree::sequence(
    @sequence.Sequence::new([@sequence.Participant::new("a")], events),
  ).unwrap()
  assert_eq(sequence.depth(), 2 * depth + 2)
  assert_eq(sequence.walk(_ => Continue), Completed)
  // The cursor's own depth limit stops at the boundary, before deeper enters.
  let cursor = sequence.cursor(depth_limit=10)
  let mut seen = 0
  while cursor.next() is Some(event) {
    assert_true(event.path.length() <= 10)
    seen += 1
  }
  assert_eq(cursor.outcome(), LimitExceeded)
  // Root, participant enter and leave, then nine nested enters.
  assert_eq(seen, 12)
}

///|
test "visit and observation budgets are cumulative across resumed reads" {
  let view = @flowchart.Flowchart::new(
    "f",
    [@flowchart.Node::new("a"), @flowchart.Node::new("b")],
    [
      @flowchart.Connection::new("ab", "a", "b"),
      @flowchart.Connection::new("ba", "b", "a"),
    ],
  )
  let tree = @observation.Tree::flowchart(view).unwrap()
  // A cyclic graph is walked by containment, once per element.
  assert_eq(tree.walk(_ => Continue), Completed)
  let cursor = tree.cursor(visits_limit=3)
  let enters = []
  for _ in 0..<2 {
    // Two separate reads share one budget.
    for _ in 0..<3 {
      if cursor.next() is Some(event) && event.phase == Enter {
        enters.push(event.ordinal)
      }
    }
  }
  assert_eq(enters, [0, 1, 2])
  assert_eq(cursor.outcome(), LimitExceeded)
  assert_eq(cursor.next(), None)
}

///|
suberror ConsumerFailed

///|
test "a consumer failure stops delivery and reaches the caller" {
  let view = @flowchart.Flowchart::new(
    "f",
    [@flowchart.Node::new("a"), @flowchart.Node::new("b")],
    [],
  )
  let tree = @observation.Tree::flowchart(view).unwrap()
  let seen = []
  let result = try
    tree.walk(event => {
      seen.push(event.ordinal)
      if event.ordinal == 1 {
        raise ConsumerFailed
      }
      Continue
    })
    |> Ok
  catch {
    e => Err(e)
  }
  assert_true(result is Err(ConsumerFailed))
  assert_eq(seen, [0, 1])
  // A fresh walk of the same revision is unaffected.
  assert_eq(tree.walk(_ => Continue), Completed)
  let cursor = tree.cursor()
  cursor.next() |> ignore
  cursor.fail()
  assert_eq(cursor.outcome(), Failed)
  assert_eq(cursor.next(), None)
}

///|
test "skip emits the leave, stop emits nothing more, in every family" {
  let view = @state.StateDiagram::new(
    "m",
    [
      @state.State::new("busy", region="root", role=Composite),
      @state.State::new("work", region="inner"),
      @state.State::new("idle", region="root"),
    ],
    [],
    regions=[
      @state.Region::new("root", members=["busy", "idle"]),
      @state.Region::new("inner", owner="busy", members=["work"]),
    ],
  )
  let tree = @observation.Tree::state(view).unwrap()
  let log = []
  let outcome = tree.walk(event => {
    log.push((event.phase, event.element.id().unwrap_or("")))
    match (event.phase, event.element) {
      (Enter, State(State({ id: "busy", .. }))) => SkipChildren
      (Enter, State(State({ id: "idle", .. }))) => Stop
      _ => Continue
    }
  })
  assert_eq(outcome, Stopped)
  assert_eq(log, [
    (Enter, "m"),
    (Enter, "root"),
    (Enter, "busy"),
    (Leave, "busy"),
    (Enter, "idle"),
  ])
}

///|
test "fold builds analysis state without a visual tree" {
  let view = @architecture.Architecture::new(
    "a",
    [@architecture.Service::new("s1"), @architecture.Service::new("s2")],
    [],
  )
  let tree = @observation.Tree::architecture(view).unwrap()
  let (count, outcome) = tree.fold(0, (n, event) => {
    if event.phase == Enter && event.element is Architecture(Service(_)) {
      (n + 1, Continue)
    } else {
      (n, Continue)
    }
  })
  assert_eq((count, outcome), (2, Completed))
}
