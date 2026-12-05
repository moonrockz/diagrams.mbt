///|
/// Data tree elements. A member owns the node it names; highlights are references.
#derive(Eq, Debug)
pub(all) enum DataTreeElement {
  Diagram(String)
  Node(@data_tree.Node)
  Member(@data_tree.Member)
  Highlight(@data_tree.Highlight)
}

///|
pub extend DataTreeElement with Eq::{equal, not_equal}

///|
pub extend DataTreeElement with @debug.Debug::{to_repr}

///|
pub fn DataTreeElement::kind_name(self : DataTreeElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Node(_) => "node"
    Member(_) => "member"
    Highlight(_) => "highlight"
  }
}

///|
pub fn DataTreeElement::id(self : DataTreeElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Node(v) => Some(v.id)
    Member(v) => Some(v.id)
    Highlight(_) => None
  }
}

///|
/// Index a data tree. The root node comes first; an object or array node owns
/// its members in order and a member owns the node that its value names, in
/// pre-order. Unreachable nodes, then highlights, follow as root children. The
/// first reference to a node owns it; repeated or cyclic references are not followed.
pub fn Tree::data_tree(
  view : @data_tree.DataTree,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(DataTree(Diagram(view.id)), limits)
  let nodes : Map[String, @data_tree.Node] = Map([])
  let slots : Map[String, Int32] = Map([])
  for i, node in view.nodes {
    if !nodes.contains(node.id) {
      nodes[node.id] = node
      slots[node.id] = i
    }
  }
  // Members are graph vertices with a "\u{0}" prefix so their ids never meet node ids.
  let members : Map[String, (@data_tree.Member, Int32)] = Map([])
  fn children(id : String) -> ReadOnlyArray[String]? {
    if id.has_prefix("\u{0}") {
      members.get(id).map(m => [m.0.value])
    } else {
      match nodes.get(id) {
        Some({ value: Object(items) | Array(items), .. }) => {
          let ids = []
          for j, entry in items {
            let key = "\u{0}" + entry.id
            if !members.contains(key) {
              members[key] = (entry, j)
            }
            ids.push(key)
          }
          Some(ReadOnlyArray::from_array(ids))
        }
        Some(_) => Some([])
        None => None
      }
    }
  }
  let roots = [(view.root, 0)]
  for node in view.nodes {
    roots.push((node.id, 0))
  }
  b.graph(roots, children, (id, parent) => {
    if id.has_prefix("\u{0}") {
      let (entry, slot) = members[id]
      b.add(DataTree(Member(entry)), span=entry.source, parent~, slot~)
    } else {
      let node = nodes[id]
      b.add(DataTree(Node(node)), span=node.source, parent~, slot=slots[id])
    }
  })
  for slot, highlight in view.highlights {
    b.add(DataTree(Highlight(highlight)), slot~) |> ignore
  }
  b.finish(revision)
}
