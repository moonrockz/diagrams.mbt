///|
/// BPMN elements. Flows, boundary attachments and group membership are references.
#derive(Eq, Debug)
pub(all) enum BpmnElement {
  Diagram(String)
  Node(@bpmn.Node)
  Flow(@bpmn.Flow)
}

///|
pub extend BpmnElement with Eq::{equal, not_equal}

///|
pub extend BpmnElement with @debug.Debug::{to_repr}

///|
pub fn BpmnElement::kind_name(self : BpmnElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Node(_) => "node"
    Flow(_) => "flow"
  }
}

///|
pub fn BpmnElement::id(self : BpmnElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Node(v) => Some(v.id)
    Flow(v) => Some(v.id)
  }
}

///|
/// Index a BPMN view. Root children are nodes, then flows, in model order. A
/// node belongs to its subprocess, else its innermost lane, else its pool. A
/// boundary event stays with that owner; `attached_to` and group membership
/// are references. A repeated node identifier fails only when an owner names
/// it (`ambiguous-node`).
pub fn Tree::bpmn(
  view : @bpmn.Bpmn,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Bpmn(Diagram(view.id)), limits)
  let nodes = view.nodes.map(node => {
    let index = b.add(Bpmn(Node(node)), slot=b.slot("node"))
    b.register("node", node.id, index)
    index
  })
  for flow in view.flows {
    b.add(Bpmn(Flow(flow)), slot=b.slot("flow")) |> ignore
  }
  for i, node in view.nodes {
    let own = node.ownership
    let lanes = own.lanes.iter().filter(id => id != node.id).to_array()
    let owner = match own.subprocess {
      Some(id) if id != node.id => Some(id)
      _ =>
        match lanes.last() {
          Some(id) => Some(id)
          None =>
            match own.pool {
              Some(id) if id != node.id => Some(id)
              _ => None
            }
        }
    }
    if owner is Some(id) {
      b.own(nodes[i], b.container("node", id))
    }
  }
  b.finish(revision)
}
