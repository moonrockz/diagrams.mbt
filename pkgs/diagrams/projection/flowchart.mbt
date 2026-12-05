///|
#derive(Eq, Debug)
pub(all) enum Status {
  Active
  Selected
  Warning
  Failed
}

///|
pub extend Status with Eq::{equal, not_equal}

///|
pub extend Status with @debug.Debug::{to_repr}

///|
/// A partial override for one node in the current flowchart's node array.
/// Later overrides win per property; omit all overrides to inherit the baseline.
pub(all) struct NodeOverride {
  index : Int32
  label : String?
  shape : String?
  status : Status?
}

///|
pub struct VisualNode {
  key : String
  origin : @observation.Handle
  node : @flowchart.Node
  status : Status?
}

///|
/// The first projection adapter. The layout model retains edges and grouping;
/// visual nodes retain revision-owned origins for custom rendering consumers.
pub struct FlowchartView {
  model : @flowchart.Flowchart
  tree : @observation.Tree
  nodes : ReadOnlyArray[VisualNode]
}

///|
pub fn flowchart(
  source : @flowchart.Flowchart,
  overrides~ : ArrayView[NodeOverride] = [],
) -> Result[FlowchartView, String] {
  let tree = match @observation.Tree::flowchart(source) {
    Ok(tree) => tree
    Err(error) => return Err(error)
  }
  let nodes = source.nodes.iter().to_array()
  let statuses : Array[Status?] = Array::make(nodes.length(), None)
  for patch in overrides {
    if patch.index < 0 || patch.index >= nodes.length() {
      return Err("invalid-node-index")
    }
    let node = nodes[patch.index]
    nodes[patch.index] = @flowchart.Node::new(
      node.id,
      label=patch.label.unwrap_or(node.label),
      shape=patch.shape.unwrap_or(node.shape),
      label_kind=node.label_kind,
      metadata=node.metadata[:],
      lane?=node.lane,
      groups=node.groups[:],
      properties?=node.properties,
      role=node.role,
      regions=node.regions[:],
      origin?=node.origin,
    )
    if patch.status is Some(status) {
      statuses[patch.index] = Some(status)
    }
  }
  let first = 1 + source.lanes.length() + source.groups.length()
  let visuals = nodes.mapi((i, node) => VisualNode::{
    key: "node/\{first + i}/body",
    origin: tree.handle(first + i).unwrap(),
    node,
    status: statuses[i],
  })
  Ok({
    model: source.with_nodes(nodes),
    tree,
    nodes: ReadOnlyArray::from_array(visuals),
  })
}
