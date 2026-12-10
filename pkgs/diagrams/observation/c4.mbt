///|
/// C4 diagram elements: boundaries own nested boundaries and elements; relationships sit at root.
#derive(Eq, Debug)
pub(all) enum C4Element {
  Diagram(String)
  Boundary(@c4.Boundary)
  Element(@c4.Element)
  Relationship(@c4.Relationship)
}

///|
pub extend C4Element with Eq::{equal, not_equal}

///|
pub extend C4Element with @debug.Debug::{to_repr}

///|
pub fn C4Element::kind_name(self : C4Element) -> String {
  match self {
    Diagram(_) => "diagram"
    Boundary(_) => "boundary"
    Element(_) => "element"
    Relationship(_) => "relationship"
  }
}

///|
pub fn C4Element::id(self : C4Element) -> String? {
  match self {
    Diagram(id) => Some(id)
    Boundary(v) => Some(v.id)
    Element(v) => Some(v.id)
    Relationship(v) => Some(v.id)
  }
}

///|
/// Index a C4 diagram. Boundaries own nested boundaries and elements; relationships sit at root.
pub fn Tree::c4(
  view : @c4.C4Diagram,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(C4(Diagram(view.id)), limits)
  let b_indices = view.boundaries.map(bound => {
    let idx = b.add(
      C4(Boundary(bound)),
      span=binding_span(bound.origin),
      slot=b.slot("boundary"),
    )
    b.register("boundary", bound.id, idx)
    idx
  })
  let e_indices = view.elements.map(elem => {
    b.add(
      C4(Element(elem)),
      span=binding_span(elem.origin),
      slot=b.slot("element"),
    )
  })
  for rel in view.relationships {
    b.add(
      C4(Relationship(rel)),
      span=binding_span(rel.origin),
      slot=b.slot("relationship"),
    )
    |> ignore
  }
  for i, bound in view.boundaries {
    if bound.parent is Some(pid) {
      b.own(b_indices[i], b.container("boundary", pid))
    }
  }
  for i, elem in view.elements {
    if elem.parent is Some(pid) {
      b.own(e_indices[i], b.container("boundary", pid))
    }
  }
  b.finish(revision)
}
