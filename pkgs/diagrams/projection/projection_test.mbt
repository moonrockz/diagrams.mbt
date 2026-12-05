///|
/// Application state: the run status of each task id.
priv struct Run {
  failed : Array[String]
  running : Array[String]
}

///|
/// View state: the selected element, by handle.
priv struct Selection {
  selected : @observation.Handle?
}

///|
fn flowchart_model() -> @projection.Model {
  @projection.Model::new(
    Flowchart(
      @flowchart.Flowchart::new(
        "f",
        [
          @flowchart.Node::new("a", label="A", groups=["g"]),
          @flowchart.Node::new("b", label="B", groups=["g"]),
          @flowchart.Node::new("c", label="C"),
        ],
        [
          @flowchart.Connection::new("ab", "a", "b"),
          @flowchart.Connection::new("bc", "b", "c"),
        ],
        groups=[@flowchart.Group::new("g", label="Group")],
      ),
    ),
  ).unwrap()
}

///|
fn handle_of(model : @projection.Model, id : String) -> @observation.Handle {
  model.tree.handle(model.tree.find(id)[0]).unwrap()
}

///|
/// Failure fills with the failed role; selection adds an outline.
fn policies() -> Array[@projection.Policy[Run, Selection]] {
  [
    @projection.Policy::each((context, handle, element) => {
      match element.id() {
        Some(id) if context.state.failed.contains(id) =>
          Some(
            @projection.Override::new(handle, status=Failed, decorations=[
              ("failure", Badge("!", Status(Failed))),
            ]),
          )
        Some(id) if context.state.running.contains(id) =>
          Some(@projection.Override::new(handle, status=Active))
        _ => None
      }
    }),
    @projection.Policy::new(context => {
      match context.view.selected {
        Some(handle) =>
          [
            @projection.Override::new(handle, decorations=[
              ("selection", Outline(Status(Selected))),
            ]),
          ]
        None => []
      }
    }),
  ]
}

///|
test "a custom renderer reads keys, origins and roles from public values" {
  let model = flowchart_model()
  let view = @projection.project(
    model,
    { failed: ["b"], running: [], },
    { selected: Some(handle_of(model, "b")), },
    policies=policies(),
  ).unwrap()
  // A custom text renderer over the logical view.
  let lines = []
  for visual in view.visuals {
    if visual.element is Flowchart(Node(node)) {
      let status = match visual.appearance.status {
        Some(Failed) => " failed"
        Some(_) => " status"
        None => ""
      }
      let role = match visual.role {
        Body => "body"
        Decoration(name) => "decoration " + name
      }
      lines.push("\{visual.key} \{node.id} \{role}\{status}")
    }
  }
  inspect(
    lines.join("\n"),
    content=(
      #|2/body a body
      #|3/body b body failed
      #|3/decoration/failure b decoration failure
      #|3/decoration/selection b decoration selection
      #|4/body c body
    ),
  )
  // Several visuals share one origin with distinct keys.
  let b = view.visuals_of(handle_of(model, "b"))
  assert_eq(b.length(), 3)
  assert_true(b.iter().all(v => v.origin == handle_of(model, "b")))
  assert_eq(view.layout, model.diagram)
  assert_eq(view.findings.length(), 0)
}

///|
test "partial overrides compose in caller order; later values win per property" {
  let model = flowchart_model()
  let a = handle_of(model, "a")
  let view = @projection.apply_overrides(model, [
    @projection.Override::new(
      a,
      status=Failed,
      label="First",
      fill=Literal("#ff0000"),
    ),
    @projection.Override::new(a, fill=Literal("#00ff00")),
    @projection.Override::new(a, decorations=[
      ("x", Outline(Literal("#000000"))),
    ]),
    @projection.Override::new(a, decorations=[
      ("x", Outline(Literal("#ffffff"))),
    ]),
  ]).unwrap()
  let body = view.visual("2/body").unwrap()
  assert_eq(body.appearance.status, Some(Failed))
  assert_eq(body.appearance.fill, Some(Literal("#00ff00")))
  assert_eq(body.appearance.ink, None)
  assert_eq(body.label, Some("First"))
  assert_eq(
    view.visual("2/decoration/x").unwrap().decoration,
    Some(Outline(Literal("#ffffff"))),
  )
  guard view.layout is Flowchart(layout) else { fail("flowchart") }
  assert_eq(layout.nodes[0].label, "First")
  assert_eq(layout.nodes[0].shape, model.diagram |> node_shape(0))
}

///|
fn node_shape(diagram : @render.Diagram, index : Int32) -> String {
  guard diagram is Flowchart(view) else { abort("flowchart") }
  view.nodes[index].shape
}

///|
test "duplicate decoration keys in one override fail" {
  let model = flowchart_model()
  let a = handle_of(model, "a")
  assert_eq(
    @projection.apply_overrides(model, [
      @projection.Override::new(a, decorations=[
        ("x", Outline(Status(Selected))),
        ("x", Badge("1", Status(Warning))),
      ]),
    ]).map(_ => ()),
    Err(DuplicateKey("2/decoration/x")),
  )
}

///|
test "session updates match fresh projection and keep keys stable" {
  let model = flowchart_model()
  let selected = { selected: Some(handle_of(model, "b")), }
  let session = @projection.Session::new(
    model,
    { failed: [], running: ["b"], },
    selected,
    policies=policies(),
  ).unwrap()
  let before = session.view()
  // External task update: running -> failed while the selection stays.
  let after = session.update(state={ failed: ["b"], running: [], }).unwrap()
  let fresh = @projection.project(
    model,
    { failed: ["b"], running: [], },
    selected,
    policies=policies(),
  ).unwrap()
  assert_true(after.equivalent(fresh))
  assert_eq(session.revision(), 2)
  assert_eq(after.revision, 2)
  let body = after.visual("3/body").unwrap()
  assert_eq(body.appearance.status, Some(Failed))
  assert_true(after.visual("3/decoration/selection") is Some(_))
  // Body keys are equal across the state update.
  assert_eq(
    before.visuals.iter().filter(v => v.role == Body).map(v => v.key).to_array(),
    after.visuals.iter().filter(v => v.role == Body).map(v => v.key).to_array(),
  )
  // Recovery recomputes from the baseline, not from the failed appearance.
  let recovered = session.update(state={ failed: [], running: [], }).unwrap()
  assert_true(recovered.visual("3/body").unwrap().appearance.is_baseline())
  assert_eq(recovered.visual("3/decoration/failure"), None)
}

///|
test "a new model revision with old handles is a mismatch and keeps the last view" {
  let model = flowchart_model()
  let session = @projection.Session::new(
    model,
    { failed: [], running: [], },
    { selected: Some(handle_of(model, "a")), },
    policies=policies(),
  ).unwrap()
  let last = session.view()
  // An equal model indexed again is another revision: no matching by text.
  let revised = flowchart_model()
  assert_eq(session.update(model=revised).map(_ => ()), Err(RevisionMismatch))
  assert_eq(session.error(), Some(RevisionMismatch))
  assert_true(session.view().equivalent(last))
  assert_eq(session.revision(), 1)
  // An explicit mapping supplies new handles, and the update succeeds.
  let mapped = session
    .update(model=revised, view={ selected: Some(handle_of(revised, "a")), })
    .unwrap()
  assert_eq(mapped.revision, 2)
  assert_true(mapped.visual("2/decoration/selection") is Some(_))
  assert_eq(session.error(), None)
}

///|
test "collapsing a group maps descendants without changing the model" {
  let model = flowchart_model()
  let g = handle_of(model, "g")
  let view = @projection.apply_overrides(model, [
    @projection.Override::new(g, collapsed=true),
  ]).unwrap()
  assert_eq(view.visual("2/body").unwrap().collapsed_into, Some(g))
  assert_eq(view.visual("4/body").unwrap().collapsed_into, None)
  assert_true(view.visual("1/body").unwrap().collapsed)
  guard view.layout is Flowchart(layout) && model.diagram is Flowchart(source) else {
    fail("flowchart")
  }
  assert_false(layout.groups[0].expanded)
  assert_true(source.groups[0].expanded)
}

///|
test "hiding a node removes it and its connections from the layout input only" {
  let model = flowchart_model()
  let view = @projection.apply_overrides(model, [
    @projection.Override::new(handle_of(model, "b"), hidden=true),
  ]).unwrap()
  guard view.layout is Flowchart(layout) else { fail("flowchart") }
  assert_eq(layout.nodes.iter().map(n => n.id).to_array(), ["a", "c"])
  assert_eq(layout.connections.length(), 0)
  // The model and its index still hold the node for analysis.
  assert_eq(model.tree.find("b").length(), 1)
  assert_true(view.visual("3/body").unwrap().hidden)
}

///|
test "label overrides reach the layout input of each family" {
  fn relabel(diagram : @render.Diagram, id : String) -> @render.Diagram {
    let model = @projection.Model::new(diagram).unwrap()
    let target = model.tree.handle(model.tree.find(id)[0]).unwrap()
    @projection.apply_overrides(model, [
      @projection.Override::new(target, label="Changed"),
    ]).unwrap().layout
  }
  guard relabel(
      Swimlane(
        @swimlane.Swimlane::new("s", [@swimlane.Node::new("n")], [], groups=[
          @swimlane.Group::new("g"),
        ]),
      ),
      "n",
    )
    is Swimlane(s) else {
    fail("swimlane")
  }
  assert_eq(s.nodes[0].label, "Changed")
  guard relabel(
      State(
        @state.StateDiagram::new(
          "m",
          [@state.State::new("idle", region="r")],
          [],
          regions=[@state.Region::new("r", members=["idle"])],
        ),
      ),
      "idle",
    )
    is State(m) else {
    fail("state")
  }
  assert_eq(m.states[0].label, "Changed")
  guard relabel(
      Bpmn(@bpmn.Bpmn::new("p", [@bpmn.Node::new("t", Task, label="T")], [])),
      "t",
    )
    is Bpmn(p) else {
    fail("bpmn")
  }
  assert_eq(p.nodes[0].label, "Changed")
  guard relabel(
      Architecture(
        @architecture.Architecture::new(
          "a",
          [@architecture.Service::new("db")],
          [],
        ),
      ),
      "db",
    )
    is Architecture(a) else {
    fail("architecture")
  }
  assert_eq(a.services[0].label, "Changed")
  // A nested sequence message is rebuilt through its frame and section.
  let sequence = @sequence.Sequence::new(
    [@sequence.Participant::new("x"), @sequence.Participant::new("y")],
    [
      Frame(
        @sequence.Frame::new(
          Loop,
          @sequence.Section::new([
            Message(@sequence.Message::new("x", "y", "old")),
          ]),
        ),
      ),
    ],
  )
  let model = @projection.Model::new(Sequence(sequence)).unwrap()
  let message = (0)
    .until(model.tree.length())
    .filter(i => model.tree.element(i) is Some(Sequence(Event(Message(_)))))
    .collect()[0]
  guard @projection.apply_overrides(model, [
      @projection.Override::new(
        model.tree.handle(message).unwrap(),
        label="new",
      ),
    ]).unwrap().layout
    is Sequence(changed) else {
    fail("sequence")
  }
  guard changed.events[0] is Frame(frame) &&
    frame.sections[0].events[0] is Message(m) else {
    fail("nested message")
  }
  assert_eq(m.label, "new")
}

///|
test "families report overrides they cannot apply" {
  let model = @projection.Model::new(
    Regex(@regex.Regex::new("r", "x", [@regex.Node::new("x", Literal("x"))])),
  ).unwrap()
  let view = @projection.apply_overrides(model, [
    @projection.Override::new(
      model.tree.handle(1).unwrap(),
      label="nope",
      status=Warning,
    ),
  ]).unwrap()
  assert_eq(view.findings.length(), 1)
  assert_eq(view.findings[0].code, "projection/unsupported-override")
  assert_eq(view.layout, model.diagram)
  // Appearance still applies; only the layout input is unchanged.
  assert_eq(view.visual("1/body").unwrap().appearance.status, Some(Warning))
}
