///|
/// Immutable domain model for Mermaid Requirement (`requirementDiagram`) diagrams.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "requirement/duplicate-id", "requirement/duplicate-relationship", "requirement/missing-endpoint",
  "requirement/invalid-limits", "requirement/model-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum RequirementKind {
  Requirement
  Functional
  Interface
  Performance
  Physical
  DesignConstraint
  Unsupported(String)
}

///|
pub extend RequirementKind with Eq::{equal, not_equal}

///|
pub extend RequirementKind with @debug.Debug::{to_repr}

///|
pub fn RequirementKind::parse(value : String) -> RequirementKind {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "requirement" => Requirement
    "functionalrequirement" => Functional
    "interfacerequirement" => Interface
    "performancerequirement" => Performance
    "physicalrequirement" => Physical
    "designconstraint" => DesignConstraint
    other => Unsupported(other)
  }
}

///|
pub fn RequirementKind::keyword(self : RequirementKind) -> String {
  match self {
    Requirement => "requirement"
    Functional => "functionalRequirement"
    Interface => "interfaceRequirement"
    Performance => "performanceRequirement"
    Physical => "physicalRequirement"
    DesignConstraint => "designConstraint"
    Unsupported(name) => name
  }
}

///|
pub fn RequirementKind::stereotype(self : RequirementKind) -> String {
  match self {
    Requirement => "Requirement"
    Functional => "Functional Requirement"
    Interface => "Interface Requirement"
    Performance => "Performance Requirement"
    Physical => "Physical Requirement"
    DesignConstraint => "Design Constraint"
    Unsupported(name) => name
  }
}

///|
#derive(Eq, Debug)
pub(all) enum RiskLevel {
  Low
  Medium
  High
  Unsupported(String)
}

///|
pub extend RiskLevel with Eq::{equal, not_equal}

///|
pub extend RiskLevel with @debug.Debug::{to_repr}

///|
pub fn RiskLevel::parse(value : String) -> RiskLevel {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "low" => Low
    "medium" => Medium
    "high" => High
    other => Unsupported(other)
  }
}

///|
pub fn RiskLevel::token(self : RiskLevel) -> String {
  match self {
    Low => "low"
    Medium => "medium"
    High => "high"
    Unsupported(other) => other
  }
}

///|
#derive(Eq, Debug)
pub(all) enum VerifyMethod {
  Analysis
  Inspection
  Test
  Demonstration
  Unsupported(String)
}

///|
pub extend VerifyMethod with Eq::{equal, not_equal}

///|
pub extend VerifyMethod with @debug.Debug::{to_repr}

///|
pub fn VerifyMethod::parse(value : String) -> VerifyMethod {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "analysis" => Analysis
    "inspection" => Inspection
    "test" => Test
    "demonstration" => Demonstration
    other => Unsupported(other)
  }
}

///|
pub fn VerifyMethod::token(self : VerifyMethod) -> String {
  match self {
    Analysis => "analysis"
    Inspection => "inspection"
    Test => "test"
    Demonstration => "demonstration"
    Unsupported(other) => other
  }
}

///|
#derive(Eq, Debug)
pub(all) enum RelationshipKind {
  Contains
  Copies
  Derives
  Satisfies
  Verifies
  Refines
  Traces
  Unsupported(String)
}

///|
pub extend RelationshipKind with Eq::{equal, not_equal}

///|
pub extend RelationshipKind with @debug.Debug::{to_repr}

///|
pub fn RelationshipKind::parse(value : String) -> RelationshipKind {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "contains" => Contains
    "copies" => Copies
    "derives" => Derives
    "satisfies" => Satisfies
    "verifies" => Verifies
    "refines" => Refines
    "traces" => Traces
    other => Unsupported(other)
  }
}

///|
pub fn RelationshipKind::token(self : RelationshipKind) -> String {
  match self {
    Contains => "contains"
    Copies => "copies"
    Derives => "derives"
    Satisfies => "satisfies"
    Verifies => "verifies"
    Refines => "refines"
    Traces => "traces"
    Unsupported(other) => other
  }
}

///|
#derive(Eq, Debug)
pub struct Requirement {
  id : String
  name : String
  kind : RequirementKind
  req_id : String?
  text : String?
  risk : RiskLevel?
  verify_method : VerifyMethod?
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Requirement with Eq::{equal, not_equal}

///|
pub extend Requirement with @debug.Debug::{to_repr}

///|
pub fn Requirement::new(
  id : String,
  name~ : String = id,
  kind~ : RequirementKind = Requirement,
  req_id? : String,
  text? : String,
  risk? : RiskLevel,
  verify_method? : VerifyMethod,
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Requirement {
  { id, name, kind, req_id, text, risk, verify_method, placement, origin, }
}

///|
pub fn Requirement::with_text(
  self : Requirement,
  text : String?,
) -> Requirement {
  { ..self, text, }
}

///|
#derive(Eq, Debug)
pub struct Element {
  id : String
  name : String
  element_type : String?
  doc_ref : String?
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
  name~ : String = id,
  element_type? : String,
  doc_ref? : String,
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Element {
  { id, name, element_type, doc_ref, placement, origin, }
}

///|
#derive(Eq, Debug)
pub struct Relationship {
  id : String
  source : String
  target : String
  kind : RelationshipKind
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
  kind~ : RelationshipKind = Traces,
  origin? : @flowchart.SourceBinding,
) -> Relationship {
  { id, source, target, kind, origin, }
}

///|
#derive(Eq, Debug)
pub struct RequirementDiagram {
  id : String
  direction : @flowchart.Direction
  requirements : ReadOnlyArray[Requirement]
  elements : ReadOnlyArray[Element]
  relationships : ReadOnlyArray[Relationship]
  title : String?
  accessibility_title : String?
  accessibility_description : String?
  grid : @grid.GridSpec?
}

///|
pub extend RequirementDiagram with Eq::{equal, not_equal}

///|
pub extend RequirementDiagram with @debug.Debug::{to_repr}

///|
pub fn RequirementDiagram::new(
  id : String,
  requirements : ArrayView[Requirement],
  elements : ArrayView[Element],
  relationships : ArrayView[Relationship],
  direction~ : @flowchart.Direction = TB,
  title? : String,
  accessibility_title? : String,
  accessibility_description? : String,
  grid? : @grid.GridSpec,
) -> RequirementDiagram {
  {
    id,
    direction,
    requirements: ReadOnlyArray::from_iter(requirements.iter()),
    elements: ReadOnlyArray::from_iter(elements.iter()),
    relationships: ReadOnlyArray::from_iter(relationships.iter()),
    title,
    accessibility_title,
    accessibility_description,
    grid,
  }
}

///|
pub fn RequirementDiagram::with_requirements(
  self : RequirementDiagram,
  requirements : ArrayView[Requirement],
) -> RequirementDiagram {
  { ..self, requirements: ReadOnlyArray::from_iter(requirements.iter()), }
}

///|
pub fn RequirementDiagram::with_elements(
  self : RequirementDiagram,
  elements : ArrayView[Element],
) -> RequirementDiagram {
  { ..self, elements: ReadOnlyArray::from_iter(elements.iter()), }
}

///|
pub fn RequirementDiagram::with_relationships(
  self : RequirementDiagram,
  relationships : ArrayView[Relationship],
) -> RequirementDiagram {
  { ..self, relationships: ReadOnlyArray::from_iter(relationships.iter()), }
}

///|
pub fn RequirementDiagram::with_grid(
  self : RequirementDiagram,
  grid : @grid.GridSpec?,
) -> RequirementDiagram {
  { ..self, grid, }
}

///|
/// Bounded structural validation for a Requirement diagram.
pub fn validate(
  model : RequirementDiagram,
  nodes_limit~ : Int32 = 10000,
  relationships_limit~ : Int32 = 50000,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  if nodes_limit <= 0 || relationships_limit <= 0 || work_limit <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "requirement/invalid-limits", "Requirement limits must be positive",
      ),
    ]
  }
  if model.requirements.length() + model.elements.length() > nodes_limit ||
    model.relationships.length() > relationships_limit {
    return [
      @diagrams.Diagnostic::error(
        "requirement/model-limit", "Requirement node or relationship limit exceeded",
      ),
    ]
  }
  fn push_err(code : String, msg : String) {
    if out.length() < 256 {
      out.push(@diagrams.Diagnostic::error("requirement/" + code, msg))
    }
  }
  let ids : Map[String, Bool] = Map([])
  for r in model.requirements {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if r.id.is_empty() || ids.contains(r.id) {
      push_err("duplicate-id", "Duplicate or empty requirement ID: " + r.id)
    } else {
      ids[r.id] = true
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
  let rel_ids : Map[String, Bool] = Map([])
  for rel in model.relationships {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if rel.id.is_empty() || rel_ids.contains(rel.id) {
      push_err(
        "duplicate-relationship",
        "Duplicate or empty relationship ID: " + rel.id,
      )
    } else {
      rel_ids[rel.id] = true
    }
    if !ids.contains(rel.source) {
      push_err("missing-endpoint", "Missing relationship source: " + rel.source)
    }
    if !ids.contains(rel.target) {
      push_err("missing-endpoint", "Missing relationship target: " + rel.target)
    }
  }
  if model.grid is Some(spec) {
    let targets = ids.keys().to_array()
    let gl = @grid.Limits::new(cells=nodes_limit, work=work_limit)
    for d in @grid.validate(spec, known_targets=targets[:], limits=gl) {
      if out.length() < 256 {
        out.push(d)
      }
    }
  }
  for r in model.requirements {
    if r.placement is Some(p) {
      for d in @grid.validate_placement(r.id, p) {
        if out.length() < 256 {
          out.push(d)
        }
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
