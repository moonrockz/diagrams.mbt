///|
fn fixture() -> @observation.Tree {
  @observation.Tree::flowchart(
    @flowchart.Flowchart::new(
      "diagram",
      [
        @flowchart.Node::new("inside", groups=["group"]),
        @flowchart.Node::new("outside"),
      ],
      [@flowchart.Connection::new("loop", "inside", "inside")],
      groups=[@flowchart.Group::new("group")],
    ),
  ).unwrap()
}

///|
test "push and pull prune before observing children" {
  let tree = fixture()
  let pushed = []
  let result = tree.walk(event => {
    pushed.push((event.phase, event.ordinal))
    if event.phase == Enter && event.element is Flowchart(Group(_)) {
      SkipChildren
    } else {
      Continue
    }
  })
  assert_eq(result, Completed)
  assert_eq(pushed, [
    (Enter, 0),
    (Enter, 1),
    (Leave, 1),
    (Enter, 3),
    (Leave, 3),
    (Enter, 4),
    (Leave, 4),
    (Leave, 0),
  ])
  let pulled = []
  let cursor = tree.cursor()
  let mut control = @observation.Control::Continue
  while cursor.next(control~) is Some(event) {
    pulled.push((event.phase, event.ordinal))
    control = if event.phase == Enter && event.ordinal == 1 {
      SkipChildren
    } else {
      Continue
    }
  }
  assert_eq(pulled, pushed)
}

///|
test "stop has no ancestor leave and budgets survive resumes" {
  let cursor = fixture().cursor(observations_limit=2)
  assert_eq(cursor.next().unwrap().ordinal, 0)
  assert_eq(cursor.next().unwrap().ordinal, 1)
  assert_eq(cursor.next(), None)
  assert_eq(cursor.outcome(), LimitExceeded)
  let cursor = fixture().cursor()
  cursor.next() |> ignore
  assert_eq(cursor.next(control=Stop), None)
  assert_eq(cursor.outcome(), Stopped)
  assert_eq(cursor.next(), None)
}

///|
test "paths agree on enter and leave and handles reject another revision" {
  let tree = fixture()
  let paths = []
  tree.walk(event => {
    if event.ordinal == 2 {
      paths.push(event.path)
    }
    Continue
  })
  |> ignore
  assert_eq(paths.length(), 2)
  assert_eq(paths[0], ReadOnlyArray::from_array([0, 1, 2]))
  assert_eq(paths[0], paths[1])
  let handle = tree.handle(2).unwrap()
  assert_true(tree.resolve(handle) is Some(Flowchart(Node(_))))
  assert_eq(fixture().resolve(handle), None)
}

///|
test "containment failures are distinct from connection cycles" {
  let cycle = @flowchart.Flowchart::new("cycle", [], [], groups=[
    @flowchart.Group::new("a", parent="b"),
    @flowchart.Group::new("b", parent="a"),
  ])
  assert_true(@observation.Tree::flowchart(cycle) is Err("containment-cycle"))
  assert_true(
    @observation.Tree::flowchart(
      cycle,
      limits=@observation.IndexLimits::new(elements=1),
    )
    is Err("element-limit"),
  )
  let seen = []
  assert_eq(
    fixture().walk(event => {
      seen.push(event.ordinal)
      Continue
    }),
    Completed,
  )
  assert_eq(seen.length(), 10)
}

///|
test "nested consumers keep independent traversal state" {
  let tree = fixture()
  let outer = []
  tree.walk(event => {
    outer.push(event.ordinal)
    if event.phase == Enter && event.ordinal == 1 {
      assert_eq(tree.walk(_ => Stop), Stopped)
    }
    Continue
  })
  |> ignore
  assert_eq(outer, [0, 1, 2, 2, 1, 3, 3, 4, 4, 0])
}
