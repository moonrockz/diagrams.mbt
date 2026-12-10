///|
/// A compact containment trace: one enter line per element, indented by depth.
fn trace(tree : @observation.Tree) -> String {
  let b = StringBuilder()
  let leaves = Ref(0)
  let outcome = tree.walk(event => {
    match event.phase {
      Enter => {
        for _ in 1..<event.path.length() {
          b.write_string("  ")
        }
        b.write_string(event.element.kind_name())
        if event.element.id() is Some(id) {
          b.write_string(" " + id)
        }
        b.write_string("\n")
      }
      Leave => leaves.val += 1
    }
    Continue
  })
  assert_eq(outcome, Completed) catch {
    _ => ()
  }
  assert_eq(leaves.val, tree.length()) catch {
    _ => ()
  }
  b.to_string()
}

///|
/// Every ordinal is entered once and left once, in matching push and pull order.
fn check_identity(tree : @observation.Tree) -> Unit raise {
  let entered : Array[Int32] = Array::make(tree.length(), 0)
  let pushed = []
  assert_eq(
    tree.walk(event => {
      pushed.push(event)
      if event.phase == Enter {
        entered[event.ordinal] += 1
      }
      Continue
    }),
    Completed,
  )
  assert_true(entered.iter().all(n => n == 1))
  let cursor = tree.cursor()
  let pulled = []
  while cursor.next() is Some(event) {
    pulled.push(event)
  }
  assert_eq(pulled, pushed)
  for i in 0..<tree.length() {
    let handle = tree.handle(i).unwrap()
    assert_eq(tree.resolve(handle), tree.element(i))
  }
}

///|
test "sequence boxes own participants and frames own sections" {
  let group = @sequence.BoxGroup::new("front", "Front")
  let view = @sequence.Sequence::new(
    [
      @sequence.Participant::new("a", group~),
      @sequence.Participant::new("b"),
      @sequence.Participant::new("c", group~),
    ],
    [
      Message(@sequence.Message::new("a", "b", "hello")),
      Frame(
        @sequence.Frame::new(
          Alt,
          @sequence.Section::new([Activate("b")], label="yes"),
          rest=[
            @sequence.Section::new([
              Message(@sequence.Message::new("b", "a", "no")),
            ]),
          ],
        ),
      ),
      Note(@sequence.Note::new(Over, ["a", "b"], "done")),
    ],
  )
  let tree = @observation.Tree::sequence(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram
      #|  box front
      #|    participant a
      #|    participant c
      #|  participant b
      #|  message
      #|  frame
      #|    section
      #|      activate
      #|    section
      #|      message
      #|  note
      #|
    ),
  )
}

///|
test "bpmn nodes belong to subprocess, lane or pool; flows stay references" {
  let view = @bpmn.Bpmn::new(
    "collab",
    [
      @bpmn.Node::new("pool", Participant),
      @bpmn.Node::new(
        "lane",
        Lane,
        ownership=@bpmn.Ownership::new(pool="pool", lanes=["lane"]),
      ),
      @bpmn.Node::new(
        "sub",
        SubProcess,
        ownership=@bpmn.Ownership::new(pool="pool", lanes=["lane"]),
      ),
      @bpmn.Node::new(
        "inner",
        Task,
        ownership=@bpmn.Ownership::new(
          pool="pool",
          lanes=["lane"],
          subprocess="sub",
        ),
      ),
      @bpmn.Node::new(
        "timer",
        BoundaryEvent,
        ownership=@bpmn.Ownership::new(
          pool="pool",
          lanes=["lane"],
          attached_to="sub",
        ),
      ),
    ],
    [@bpmn.Flow::new("f", "inner", "inner")],
  )
  let tree = @observation.Tree::bpmn(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram collab
      #|  node pool
      #|    node lane
      #|      node sub
      #|        node inner
      #|      node timer
      #|  flow f
      #|
    ),
  )
}

///|
test "swimlane groups nest inside lanes" {
  let view = @swimlane.Swimlane::new(
    "s",
    [
      @swimlane.Node::new("n1", lane="l1", groups=["outer", "inner"]),
      @swimlane.Node::new("n2", lane="l2"),
      @swimlane.Node::new("n3"),
    ],
    [@swimlane.Connection::new("c", "n1", "n2")],
    lanes=[@swimlane.Lane::new("l1"), @swimlane.Lane::new("l2")],
    groups=[
      @swimlane.Group::new("outer", lane="l1"),
      @swimlane.Group::new("inner", parent="outer"),
    ],
  )
  let tree = @observation.Tree::swimlane(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram s
      #|  lane l1
      #|    group outer
      #|      group inner
      #|        node n1
      #|  lane l2
      #|    node n2
      #|  node n3
      #|  connection c
      #|
    ),
  )
}

///|
test "state regions belong to composite states" {
  let view = @state.StateDiagram::new(
    "machine",
    [
      @state.State::new("idle", region="root"),
      @state.State::new("busy", region="root", role=Composite),
      @state.State::new("work", region="busy-r"),
    ],
    [@state.Transition::new("t", "idle", "busy")],
    regions=[
      @state.Region::new("root", members=["idle", "busy"]),
      @state.Region::new("busy-r", owner="busy", members=["work"]),
    ],
    notes=[@state.Note::new("n", "note", targets=["idle"], region="root")],
  )
  let tree = @observation.Tree::state(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram machine
      #|  region root
      #|    state idle
      #|    state busy
      #|      region busy-r
      #|        state work
      #|    note n
      #|  transition t
      #|
    ),
  )
}

///|
test "architecture groups own services and junctions" {
  let view = @architecture.Architecture::new(
    "arch",
    [
      @architecture.Service::new("db", parent="api"),
      @architecture.Service::new("web"),
    ],
    [
      @architecture.Connection::new(
        "c",
        @architecture.Endpoint::new("web", Right),
        @architecture.Endpoint::new("db", Left),
      ),
    ],
    groups=[@architecture.Group::new("api")],
    junctions=[@architecture.Junction::new("j", parent="api")],
    alignments=[@architecture.Alignment::new(Row, ["web", "db"])],
  )
  let tree = @observation.Tree::architecture(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram arch
      #|  group api
      #|    service db
      #|    junction j
      #|  service web
      #|  connection c
      #|  alignment
      #|
    ),
  )
}

///|
test "regex follows children in drawing order and terminates on cycles" {
  let view = @regex.Regex::new("re", "seq", [
    @regex.Node::new("a", Literal("a")),
    @regex.Node::new("seq", Sequence(["a", "rep", "a"])),
    @regex.Node::new("rep", Repeat(@regex.Bounds::new(0), "loop")),
    @regex.Node::new("loop", Group(Capturing, "rep")),
    @regex.Node::new("orphan", Literal("z")),
  ])
  let tree = @observation.Tree::regex(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram re
      #|  node seq
      #|    node a
      #|    node rep
      #|      node loop
      #|  node orphan
      #|
    ),
  )
}

///|
test "ebnf rules own bodies and notes keep their place" {
  let view = @ebnf.Grammar::new(
    "g",
    [
      Rule(@ebnf.Rule::new("r1", "expr", body="choice")),
      Note("n1", "a note"),
      Rule(@ebnf.Rule::new("r2", "term", body="t")),
    ],
    [
      @ebnf.Node::new("choice", Choice(["t", "ref"])),
      @ebnf.Node::new("t", Terminal("x", Double)),
      @ebnf.Node::new("ref", Reference("term", Some("r2"))),
    ],
  )
  let tree = @observation.Tree::ebnf(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram g
      #|  rule r1
      #|    node choice
      #|      node t
      #|      node ref
      #|  note n1
      #|  rule r2
      #|
    ),
  )
}

///|
test "data tree members own their values" {
  let view = @data_tree.DataTree::new(
    "d",
    "root",
    [
      @data_tree.Node::object("root", [
        @data_tree.Member::named("m1", "a", "v1"),
        @data_tree.Member::named("m2", "b", "list"),
      ]),
      @data_tree.Node::new("v1", Number("1")),
      @data_tree.Node::array("list", [@data_tree.Member::index("m3", 0, "root")]),
    ],
    highlights=[@data_tree.Highlight::new(["v1"])],
  )
  let tree = @observation.Tree::data_tree(view).unwrap()
  check_identity(tree)
  inspect(
    trace(tree),
    content=(
      #|diagram d
      #|  node root
      #|    member m1
      #|      node v1
      #|    member m2
      #|      node list
      #|        member m3
      #|  highlight
      #|
    ),
  )
}

///|
test "every Diagram variant indexes through Tree::of" {
  let diagrams : Array[@render.Diagram] = [
    Sequence(@sequence.Sequence::new([], [])),
    Bpmn(@bpmn.Bpmn::new("b", [], [])),
    Swimlane(@swimlane.Swimlane::new("s", [], [])),
    State(@state.StateDiagram::new("st", [], [])),
    Flowchart(@flowchart.Flowchart::new("f", [], [])),
    Architecture(@architecture.Architecture::new("a", [], [])),
    Regex(@regex.Regex::new("r", "x", [@regex.Node::new("x", Literal("x"))])),
    Ebnf(@ebnf.Grammar::new("e", [], [])),
    DataTree(
      @data_tree.DataTree::new("d", "n", [@data_tree.Node::new("n", Null)]),
    ),
  ]
  for diagram in diagrams {
    let tree = @observation.Tree::of(diagram).unwrap()
    assert_eq(tree.element(0).unwrap().family(), diagram.kind_name())
    check_identity(tree)
  }
}

///|
test "observe agentflow containment with cursor skip and handle lookup" {
  let model = @agentflow.AgentFlow::new(
    "af1",
    [
      @agentflow.Step::new("in1", label="Prompt", kind=Input, flow="f1"),
      @agentflow.Step::new("t1", label="Run", kind=Tool, flow="f1"),
    ],
    [@agentflow.Edge::new("e1", "in1", "t1")],
    flows=[@agentflow.Flow::new("f1", label="Agent")],
    connectors=[
      @agentflow.Connector::new("mcp1", label="GitHub", protocol="mcp"),
    ],
  )
  let tree = @observation.Tree::of(
    @render.Diagram::AgentFlow(model),
    revision=7,
  ).unwrap()
  let cursor = tree.cursor()
  let entered : Array[String] = []
  while cursor.next() is Some(ev) {
    if ev.phase == Enter {
      entered.push(ev.element.kind_name())
    }
  }
  assert_eq(cursor.outcome(), Completed)
  assert_eq(entered, ["diagram", "flow", "step", "step", "connector", "edge"])
  let h = tree.handle(1).unwrap()
  assert_true(tree.resolve(h) is Some(AgentFlow(Flow(_))))
}
