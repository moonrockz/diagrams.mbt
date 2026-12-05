///|
/// EBNF elements. A rule reference names another rule by reference.
#derive(Eq, Debug)
pub(all) enum EbnfElement {
  Diagram(String)
  Rule(@ebnf.Rule)
  Note(String, String)
  Node(@ebnf.Node)
}

///|
pub extend EbnfElement with Eq::{equal, not_equal}

///|
pub extend EbnfElement with @debug.Debug::{to_repr}

///|
pub fn EbnfElement::kind_name(self : EbnfElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Rule(_) => "rule"
    Note(_, _) => "note"
    Node(_) => "node"
  }
}

///|
pub fn EbnfElement::id(self : EbnfElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Rule(v) => Some(v.id)
    Note(id, _) => Some(id)
    Node(v) => Some(v.id)
  }
}

///|
/// Index a grammar. Root children are items in model order; a rule owns its
/// body, and a node owns `Node::children` in pre-order. Unreachable nodes
/// follow as root children. The first reference to a node owns it; repeated
/// or cyclic references are not followed.
pub fn Tree::ebnf(
  view : @ebnf.Grammar,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Ebnf(Diagram(view.id)), limits)
  let nodes : Map[String, @ebnf.Node] = Map([])
  let slots : Map[String, Int32] = Map([])
  for i, node in view.nodes {
    if !nodes.contains(node.id) {
      nodes[node.id] = node
      slots[node.id] = i
    }
  }
  let visited : Map[String, Bool] = Map([])
  let add = (id : String, parent : Int32) => {
    visited[id] = true
    let node = nodes[id]
    b.add(Ebnf(Node(node)), span=node.source, parent~, slot=slots[id])
  }
  for slot, item in view.items {
    match item {
      Rule(rule) => {
        let index = b.add(Ebnf(Rule(rule)), span=rule.source, slot~)
        if rule.body is Some(body) && !visited.contains(body) {
          b.graph(
            [(body, index)],
            id => {
              if visited.contains(id) {
                None
              } else {
                nodes.get(id).map(n => n.children())
              }
            },
            add,
          )
        }
      }
      Note(id, text) => b.add(Ebnf(Note(id, text)), slot~) |> ignore
    }
  }
  b.graph(
    view.nodes.map(n => (n.id, 0)).iter().to_array(),
    id => {
      if visited.contains(id) {
        None
      } else {
        nodes.get(id).map(n => n.children())
      }
    },
    add,
  )
  b.finish(revision)
}
