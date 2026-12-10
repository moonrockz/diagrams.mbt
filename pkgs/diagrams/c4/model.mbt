///|
/// Unified immutable domain model for Mermaid C4 diagrams:
/// `C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, and `C4Deployment`.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "c4/duplicate-id", "c4/duplicate-relationship", "c4/missing-parent", "c4/ownership-cycle",
  "c4/missing-endpoint", "c4/invalid-limits", "c4/model-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum C4Kind {
  Context
  Container
  Component
  Dynamic
  Deployment
}

///|
pub extend C4Kind with Eq::{equal, not_equal}

///|
pub extend C4Kind with @debug.Debug::{to_repr}

///|
pub fn C4Kind::parse(header : String) -> C4Kind? {
  match header.trim(chars=" \t\r\n").to_owned() {
    "C4Context" => Some(Context)
    "C4Container" => Some(Container)
    "C4Component" => Some(Component)
    "C4Dynamic" => Some(Dynamic)
    "C4Deployment" => Some(Deployment)
    _ => None
  }
}

///|
pub fn C4Kind::header(self : C4Kind) -> String {
  match self {
    Context => "C4Context"
    Container => "C4Container"
    Component => "C4Component"
    Dynamic => "C4Dynamic"
    Deployment => "C4Deployment"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum BoundaryKind {
  Enterprise
  System
  Container
  DeploymentNode
  Boundary
}

///|
pub extend BoundaryKind with Eq::{equal, not_equal}

///|
pub extend BoundaryKind with @debug.Debug::{to_repr}

///|
pub fn BoundaryKind::stereotype(self : BoundaryKind) -> String {
  match self {
    Enterprise => "Enterprise"
    System => "System"
    Container => "Container"
    DeploymentNode => "Deployment Node"
    Boundary => "Boundary"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum ElementKind {
  Person
  System
  SystemDb
  SystemQueue
  Container
  ContainerDb
  ContainerQueue
  Component
  ComponentDb
  ComponentQueue
  DeploymentNode
}

///|
pub extend ElementKind with Eq::{equal, not_equal}

///|
pub extend ElementKind with @debug.Debug::{to_repr}

///|
pub fn ElementKind::stereotype(self : ElementKind, external : Bool) -> String {
  let base = match self {
    Person => "Person"
    System => "Software System"
    SystemDb => "System Database"
    SystemQueue => "System Queue"
    Container => "Container"
    ContainerDb => "Container Database"
    ContainerQueue => "Container Queue"
    Component => "Component"
    ComponentDb => "Component Database"
    ComponentQueue => "Component Queue"
    DeploymentNode => "Deployment Node"
  }
  if external {
    base + " (External)"
  } else {
    base
  }
}

///|
#derive(Eq, Debug)
pub(all) enum RelationshipKind {
  Rel
  BiRel
  RelBack
  RelIndex
}

///|
pub extend RelationshipKind with Eq::{equal, not_equal}

///|
pub extend RelationshipKind with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) enum DirectionHint {
  Auto
  Up
  Down
  Left
  Right
}

///|
pub extend DirectionHint with Eq::{equal, not_equal}

///|
pub extend DirectionHint with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct LayoutHint {
  shapes_in_row : Int32?
  boundaries_in_row : Int32?
}

///|
pub extend LayoutHint with Eq::{equal, not_equal}

///|
pub extend LayoutHint with @debug.Debug::{to_repr}

///|
pub fn LayoutHint::new(
  shapes_in_row? : Int32,
  boundaries_in_row? : Int32,
) -> LayoutHint {
  { shapes_in_row, boundaries_in_row, }
}

///|
#derive(Eq, Debug)
pub struct Boundary {
  id : String
  label : String
  kind : BoundaryKind
  boundary_type : String?
  parent : String?
  tags : String?
  link : String?
  sprite : String?
  expanded : Bool
  origin : @flowchart.SourceBinding?
}

///|
pub extend Boundary with Eq::{equal, not_equal}

///|
pub extend Boundary with @debug.Debug::{to_repr}

///|
pub fn Boundary::new(
  id : String,
  label~ : String = id,
  kind~ : BoundaryKind = Boundary,
  boundary_type? : String,
  parent? : String,
  tags? : String,
  link? : String,
  sprite? : String,
  expanded~ : Bool = true,
  origin? : @flowchart.SourceBinding,
) -> Boundary {
  {
    id,
    label,
    kind,
    boundary_type,
    parent,
    tags,
    link,
    sprite,
    expanded,
    origin,
  }
}

///|
pub fn Boundary::with_label(self : Boundary, label : String) -> Boundary {
  { ..self, label, }
}

///|
pub fn Boundary::with_expanded(self : Boundary, expanded : Bool) -> Boundary {
  { ..self, expanded, }
}

///|
#derive(Eq, Debug)
pub struct Element {
  id : String
  label : String
  kind : ElementKind
  external : Bool
  technology : String?
  description : String?
  parent : String?
  tags : String?
  link : String?
  sprite : String?
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Element with Eq::{equal, not_equal}

///|
pub extend Element with @debug.Debug::{to_repr}

///|
pub fn Element::new(
  id : String,
  label~ : String = id,
  kind~ : ElementKind = System,
  external~ : Bool = false,
  technology? : String,
  description? : String,
  parent? : String,
  tags? : String,
  link? : String,
  sprite? : String,
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Element {
  {
    id,
    label,
    kind,
    external,
    technology,
    description,
    parent,
    tags,
    link,
    sprite,
    placement,
    origin,
  }
}

///|
pub fn Element::with_label(self : Element, label : String) -> Element {
  { ..self, label, }
}

///|
#derive(Eq, Debug)
pub struct Relationship {
  id : String
  source : String
  target : String
  label : String
  technology : String?
  description : String?
  kind : RelationshipKind
  direction_hint : DirectionHint
  index : String?
  tags : String?
  link : String?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Relationship with Eq::{equal, not_equal}

///|
pub extend Relationship with @debug.Debug::{to_repr}

///|
pub fn Relationship::new(
  id : String,
  source : String,
  target : String,
  label~ : String = "",
  technology? : String,
  description? : String,
  kind~ : RelationshipKind = Rel,
  direction_hint~ : DirectionHint = Auto,
  index? : String,
  tags? : String,
  link? : String,
  origin? : @flowchart.SourceBinding,
) -> Relationship {
  {
    id,
    source,
    target,
    label,
    technology,
    description,
    kind,
    direction_hint,
    index,
    tags,
    link,
    origin,
  }
}

///|
pub fn Relationship::with_label(
  self : Relationship,
  label : String,
) -> Relationship {
  { ..self, label, }
}

///|
#derive(Eq, Debug)
pub struct C4Diagram {
  id : String
  kind : C4Kind
  boundaries : ReadOnlyArray[Boundary]
  elements : ReadOnlyArray[Element]
  relationships : ReadOnlyArray[Relationship]
  layout_hint : LayoutHint?
  title : String?
  accessibility_title : String?
  accessibility_description : String?
  grid : @grid.GridSpec?
}

///|
pub extend C4Diagram with Eq::{equal, not_equal}

///|
pub extend C4Diagram with @debug.Debug::{to_repr}

///|
pub fn C4Diagram::new(
  id : String,
  kind : C4Kind,
  elements : ArrayView[Element],
  relationships : ArrayView[Relationship],
  boundaries~ : ArrayView[Boundary] = [],
  layout_hint? : LayoutHint,
  title? : String,
  accessibility_title? : String,
  accessibility_description? : String,
  grid? : @grid.GridSpec,
) -> C4Diagram {
  {
    id,
    kind,
    boundaries: ReadOnlyArray::from_iter(boundaries.iter()),
    elements: ReadOnlyArray::from_iter(elements.iter()),
    relationships: ReadOnlyArray::from_iter(relationships.iter()),
    layout_hint,
    title,
    accessibility_title,
    accessibility_description,
    grid,
  }
}

///|
pub fn C4Diagram::with_boundaries(
  self : C4Diagram,
  boundaries : ArrayView[Boundary],
) -> C4Diagram {
  { ..self, boundaries: ReadOnlyArray::from_iter(boundaries.iter()), }
}

///|
pub fn C4Diagram::with_elements(
  self : C4Diagram,
  elements : ArrayView[Element],
) -> C4Diagram {
  { ..self, elements: ReadOnlyArray::from_iter(elements.iter()), }
}

///|
pub fn C4Diagram::with_relationships(
  self : C4Diagram,
  relationships : ArrayView[Relationship],
) -> C4Diagram {
  { ..self, relationships: ReadOnlyArray::from_iter(relationships.iter()), }
}

///|
/// Bounded structural validation for a C4 diagram.
pub fn validate(
  model : C4Diagram,
  nodes_limit~ : Int32 = 10000,
  relationships_limit~ : Int32 = 50000,
  depth_limit~ : Int32 = 256,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  if nodes_limit <= 0 ||
    relationships_limit <= 0 ||
    depth_limit <= 0 ||
    work_limit <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "c4/invalid-limits", "C4 limits must be positive",
      ),
    ]
  }
  if model.boundaries.length() + model.elements.length() > nodes_limit ||
    model.relationships.length() > relationships_limit {
    return [
      @diagrams.Diagnostic::error(
        "c4/model-limit", "C4 element or relationship limit exceeded",
      ),
    ]
  }
  fn push_err(code : String, msg : String) {
    if out.length() < 256 {
      out.push(@diagrams.Diagnostic::error("c4/" + code, msg))
    }
  }
  let ids : Map[String, Bool] = Map([])
  let boundary_map : Map[String, Boundary] = Map([])
  for b in model.boundaries {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if b.id.is_empty() || ids.contains(b.id) {
      push_err("duplicate-id", "Duplicate or empty boundary ID: " + b.id)
    } else {
      ids[b.id] = true
      boundary_map[b.id] = b
    }
  }
  for e in model.elements {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if e.id.is_empty() || ids.contains(e.id) {
      push_err("duplicate-id", "Duplicate or empty element ID: " + e.id)
    } else {
      ids[e.id] = true
    }
  }
  for b in model.boundaries {
    let mut cur = b.parent
    let seen : Map[String, Bool] = Map([(b.id, true)])
    let mut depth = 0
    while cur is Some(pid) {
      work += 1
      depth += 1
      if work > work_limit || depth > depth_limit {
        push_err("model-limit", "C4 boundary hierarchy depth or work exceeded")
        return ReadOnlyArray::from_array(out)
      }
      if seen.contains(pid) {
        push_err(
          "ownership-cycle",
          "Boundary ownership cycle involving " + b.id,
        )
        break
      }
      seen[pid] = true
      match boundary_map.get(pid) {
        Some(parent) => cur = parent.parent
        None => {
          push_err("missing-parent", "Missing parent boundary: " + pid)
          break
        }
      }
    }
  }
  for e in model.elements {
    if e.parent is Some(pid) && !boundary_map.contains(pid) {
      push_err(
        "missing-parent",
        "Element '\{e.id}' references missing parent boundary '\{pid}'",
      )
    }
  }
  let rel_ids : Map[String, Bool] = Map([])
  for r in model.relationships {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if r.id.is_empty() || rel_ids.contains(r.id) {
      push_err(
        "duplicate-relationship",
        "Duplicate or empty relationship ID: " + r.id,
      )
    } else {
      rel_ids[r.id] = true
    }
    if !ids.contains(r.source) {
      push_err("missing-endpoint", "Missing relationship source: " + r.source)
    }
    if !ids.contains(r.target) {
      push_err("missing-endpoint", "Missing relationship target: " + r.target)
    }
  }
  if model.grid is Some(spec) {
    let targets = ids.keys().to_array()
    let gl = @grid.Limits::new(
      cells=nodes_limit,
      depth=depth_limit,
      work=work_limit,
    )
    for d in @grid.validate(spec, known_targets=targets[:], limits=gl) {
      if out.length() < 256 {
        out.push(d)
      }
    }
  }
  for e in model.elements {
    if e.placement is Some(p) {
      for d in @grid.validate_placement(e.id, p) {
        if out.length() < 256 {
          out.push(d)
        }
      }
    }
  }
  ReadOnlyArray::from_array(out)
}
