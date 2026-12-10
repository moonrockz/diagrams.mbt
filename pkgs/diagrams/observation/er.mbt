///|
/// Entity Relationship diagram elements. Relationships sit at root and are not followed during containment walks.
#derive(Eq, Debug)
pub(all) enum ErElement {
  Diagram(String)
  Entity(@er.Entity)
  Attribute(@er.Attribute)
  Relationship(@er.Relationship)
}

///|
pub extend ErElement with Eq::{equal, not_equal}

///|
pub extend ErElement with @debug.Debug::{to_repr}

///|
pub fn ErElement::kind_name(self : ErElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Entity(_) => "entity"
    Attribute(_) => "attribute"
    Relationship(_) => "relationship"
  }
}

///|
pub fn ErElement::id(self : ErElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Entity(v) => Some(v.id)
    Attribute(v) => Some(v.name)
    Relationship(v) => Some(v.id)
  }
}

///|
/// Index an Entity Relationship diagram. Entities own their attributes; relationships sit at root.
pub fn Tree::er(
  view : @er.ErDiagram,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Er(Diagram(view.id)), limits)
  for e in view.entities {
    let e_idx = b.add(
      Er(Entity(e)),
      span=binding_span(e.origin),
      slot=b.slot("entity"),
    )
    for a in e.attributes {
      b.add(Er(Attribute(a)), parent=e_idx, slot=b.slot("attribute")) |> ignore
    }
  }
  for r in view.relationships {
    b.add(
      Er(Relationship(r)),
      span=binding_span(r.origin),
      slot=b.slot("relationship"),
    )
    |> ignore
  }
  b.finish(revision)
}
