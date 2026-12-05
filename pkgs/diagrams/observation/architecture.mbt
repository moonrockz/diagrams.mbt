///|
/// Architecture elements. Connections and alignments are references.
#derive(Eq, Debug)
pub(all) enum ArchitectureElement {
  Diagram(String)
  Group(@architecture.Group)
  Service(@architecture.Service)
  Junction(@architecture.Junction)
  Connection(@architecture.Connection)
  Alignment(@architecture.Alignment)
}

///|
pub extend ArchitectureElement with Eq::{equal, not_equal}

///|
pub extend ArchitectureElement with @debug.Debug::{to_repr}

///|
pub fn ArchitectureElement::kind_name(self : ArchitectureElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Group(_) => "group"
    Service(_) => "service"
    Junction(_) => "junction"
    Connection(_) => "connection"
    Alignment(_) => "alignment"
  }
}

///|
pub fn ArchitectureElement::id(self : ArchitectureElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Group(v) => Some(v.id)
    Service(v) => Some(v.id)
    Junction(v) => Some(v.id)
    Connection(v) => Some(v.id)
    Alignment(_) => None
  }
}

///|
/// Index an architecture view. Root children are groups, services, junctions,
/// connections and alignments in field order. A group, service or junction
/// belongs to its parent group.
pub fn Tree::architecture(
  view : @architecture.Architecture,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Architecture(Diagram(view.id)), limits)
  let groups = view.groups.map(group => {
    let index = b.add(Architecture(Group(group)), slot=b.slot("group"))
    b.register("group", group.id, index)
    index
  })
  let services = view.services.map(s => {
    b.add(Architecture(Service(s)), slot=b.slot("service"))
  })
  let junctions = view.junctions.map(j => {
    b.add(Architecture(Junction(j)), slot=b.slot("junction"))
  })
  for edge in view.connections {
    b.add(Architecture(Connection(edge)), slot=b.slot("connection")) |> ignore
  }
  for alignment in view.alignments {
    b.add(Architecture(Alignment(alignment)), slot=b.slot("alignment"))
    |> ignore
  }
  fn place(index : Int32, parent : String?) -> Unit {
    if parent is Some(id) {
      b.own(index, b.container("group", id))
    }
  }
  for i, group in view.groups {
    place(groups[i], group.parent)
  }
  for i, service in view.services {
    place(services[i], service.parent)
  }
  for i, junction in view.junctions {
    place(junctions[i], junction.parent)
  }
  b.finish(revision)
}
