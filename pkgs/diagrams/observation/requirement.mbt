///|
/// Requirement diagram elements.
#derive(Eq, Debug)
pub(all) enum RequirementElement {
  Diagram(String)
  Requirement(@requirement.Requirement)
  Element(@requirement.Element)
  Relationship(@requirement.Relationship)
}

///|
pub extend RequirementElement with Eq::{equal, not_equal}

///|
pub extend RequirementElement with @debug.Debug::{to_repr}

///|
pub fn RequirementElement::kind_name(self : RequirementElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Requirement(_) => "requirement"
    Element(_) => "element"
    Relationship(_) => "relationship"
  }
}

///|
pub fn RequirementElement::id(self : RequirementElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Requirement(v) => Some(v.id)
    Element(v) => Some(v.id)
    Relationship(v) => Some(v.id)
  }
}

///|
/// Index a Requirement diagram. Requirements, elements, and relationships sit at root.
pub fn Tree::requirement(
  view : @requirement.RequirementDiagram,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Requirement(Diagram(view.id)), limits)
  for r in view.requirements {
    b.add(
      Requirement(Requirement(r)),
      span=binding_span(r.origin),
      slot=b.slot("requirement"),
    )
    |> ignore
  }
  for e in view.elements {
    b.add(
      Requirement(Element(e)),
      span=binding_span(e.origin),
      slot=b.slot("element"),
    )
    |> ignore
  }
  for rel in view.relationships {
    b.add(
      Requirement(Relationship(rel)),
      span=binding_span(rel.origin),
      slot=b.slot("relationship"),
    )
    |> ignore
  }
  b.finish(revision)
}
