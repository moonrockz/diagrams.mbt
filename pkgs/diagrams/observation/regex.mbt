///|
/// Regex elements. Backreferences name groups by reference.
#derive(Eq, Debug)
pub(all) enum RegexElement {
  Diagram(String)
  Node(@regex.Node)
}

///|
pub extend RegexElement with Eq::{equal, not_equal}

///|
pub extend RegexElement with @debug.Debug::{to_repr}

///|
pub fn RegexElement::kind_name(self : RegexElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Node(_) => "node"
  }
}

///|
pub fn RegexElement::id(self : RegexElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Node(v) => Some(v.id)
  }
}

///|
/// Index a regex. The root node and its descendants follow `Node::children`
/// in pre-order; unreachable nodes follow as root children in model order. The
/// first reference to a node owns it; repeated or cyclic references are not
/// followed. The first node with a repeated identifier is used.
pub fn Tree::regex(
  view : @regex.Regex,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Regex(Diagram(view.id)), limits)
  let nodes : Map[String, @regex.Node] = Map([])
  let slots : Map[String, Int32] = Map([])
  for i, node in view.nodes {
    if !nodes.contains(node.id) {
      nodes[node.id] = node
      slots[node.id] = i
    }
  }
  let roots = [(view.root, 0)]
  for node in view.nodes {
    roots.push((node.id, 0))
  }
  b.graph(roots, id => nodes.get(id).map(n => n.children()), (id, parent) => {
    let node = nodes[id]
    b.add(Regex(Node(node)), span=node.source, parent~, slot=slots[id])
  })
  b.finish(revision)
}
