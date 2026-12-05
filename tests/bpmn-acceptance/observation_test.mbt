///|
/// Run one control policy over a document walk and a common model walk, and
/// keep only the flow elements that both representations share.
fn control_for(id : String?) -> @bpmn.Control {
  match id {
    Some("Sub") => SkipChildren
    Some("A") => Stop
    _ => Continue
  }
}

///|
test "common observations keep BPMN document control semantics" {
  let source = "<b:definitions xmlns:b='\{model_uri}' targetNamespace='urn:t'><b:process id='P'><b:startEvent id='S'/><b:subProcess id='Sub'><b:task id='T'/></b:subProcess><b:task id='A'/><b:endEvent id='E'/><b:sequenceFlow id='f1' sourceRef='S' targetRef='Sub'/><b:sequenceFlow id='f2' sourceRef='Sub' targetRef='A'/><b:sequenceFlow id='f3' sourceRef='A' targetRef='E'/></b:process></b:definitions>"
  let doc = @bpmn.read(source).document.unwrap()
  guard @adapter.to_diagram(doc).diagram is Some(Bpmn(view)) else {
    fail("expected a BPMN view")
  }
  let shared : Map[String, Bool] = Map(view.nodes.map(n => (n.id, true)))
  let document = []
  let documentOutcome = @bpmn.walk(
    @bpmn.DocumentTree::new(doc).tree.unwrap().root(),
    n => {
      if n.id() is Some(id) && shared.contains(id) {
        document.push((true, id))
      }
      control_for(n.id())
    },
  )
  let tree = @observation.Tree::bpmn(view).unwrap()
  let common = []
  let outcome = tree.walk(event => {
    guard event.element is Bpmn(Node(node)) else { return Continue }
    common.push((event.phase == Enter, node.id))
    match control_for(Some(node.id)) {
      Continue => Continue
      SkipChildren => SkipChildren
      Stop => Stop
    }
  })
  // The document walk reports enters only; compare them, then check leaves.
  assert_eq(common.filter(e => e.0), document)
  assert_eq(common, [
    (true, "S"),
    (false, "S"),
    (true, "Sub"),
    (false, "Sub"),
    (true, "A"),
  ])
  assert_eq(outcome, Stopped)
  ignore(documentOutcome)
  // The BPMN document API is unchanged: its own reader still prunes and stops.
  let log = []
  let reader = @bpmn.EventReader::new(
    @bpmn.DocumentTree::new(doc).tree.unwrap().root(),
  )
  while reader.next() is Some(event) {
    if event is Enter(n) {
      log.push(n.id().unwrap_or("-"))
      if n.id() == Some("Sub") {
        reader.skip_children()
      }
    }
  }
  assert_false(log.contains("T"))
  assert_true(log.contains("E"))
}
