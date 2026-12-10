///|
/// Immutable domain model for Mermaid Entity Relationship (`erDiagram`) diagrams.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "er/duplicate-entity", "er/duplicate-relationship", "er/missing-entity", "er/invalid-limits",
  "er/model-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum KeyKind {
  PK
  FK
  UK
  Other(String)
}

///|
pub extend KeyKind with Eq::{equal, not_equal}

///|
pub extend KeyKind with @debug.Debug::{to_repr}

///|
pub fn KeyKind::parse(value : String) -> KeyKind {
  match value.trim(chars=" \t\r\n").to_upper().to_owned() {
    "PK" => PK
    "FK" => FK
    "UK" => UK
    other => Other(other)
  }
}

///|
pub fn KeyKind::token(self : KeyKind) -> String {
  match self {
    PK => "PK"
    FK => "FK"
    UK => "UK"
    Other(name) => name
  }
}

///|
#derive(Eq, Debug)
pub(all) enum Cardinality {
  ZeroOrOne
  ExactlyOne
  ZeroOrMore
  OneOrMore
}

///|
pub extend Cardinality with Eq::{equal, not_equal}

///|
pub extend Cardinality with @debug.Debug::{to_repr}

///|
pub fn Cardinality::left_token(self : Cardinality) -> String {
  match self {
    ZeroOrOne => "|o"
    ExactlyOne => "||"
    ZeroOrMore => "}o"
    OneOrMore => "}|"
  }
}

///|
pub fn Cardinality::right_token(self : Cardinality) -> String {
  match self {
    ZeroOrOne => "o|"
    ExactlyOne => "||"
    ZeroOrMore => "o{"
    OneOrMore => "|{"
  }
}

///|
pub fn Cardinality::short_label(self : Cardinality) -> String {
  match self {
    ZeroOrOne => "0..1"
    ExactlyOne => "1"
    ZeroOrMore => "0..*"
    OneOrMore => "1..*"
  }
}

///|
#derive(Eq, Debug)
pub struct Attribute {
  type_name : String
  name : String
  keys : ReadOnlyArray[KeyKind]
  comment : String?
}

///|
pub extend Attribute with Eq::{equal, not_equal}

///|
pub extend Attribute with @debug.Debug::{to_repr}

///|
pub fn Attribute::new(
  type_name : String,
  name : String,
  keys~ : ArrayView[KeyKind] = [],
  comment? : String,
) -> Attribute {
  { type_name, name, keys: ReadOnlyArray::from_iter(keys.iter()), comment, }
}

///|
#derive(Eq, Debug)
pub struct Entity {
  id : String
  label : String?
  attributes : ReadOnlyArray[Attribute]
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Entity with Eq::{equal, not_equal}

///|
pub extend Entity with @debug.Debug::{to_repr}

///|
pub fn Entity::new(
  id : String,
  label? : String,
  attributes~ : ArrayView[Attribute] = [],
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Entity {
  {
    id,
    label,
    attributes: ReadOnlyArray::from_iter(attributes.iter()),
    placement,
    origin,
  }
}

///|
pub fn Entity::display_name(self : Entity) -> String {
  match self.label {
    Some(a) if !a.is_empty() => a
    _ => self.id
  }
}

///|
pub fn Entity::with_label(self : Entity, label : String?) -> Entity {
  { ..self, label, }
}

///|
pub fn Entity::with_attributes(
  self : Entity,
  attributes : ArrayView[Attribute],
) -> Entity {
  { ..self, attributes: ReadOnlyArray::from_iter(attributes.iter()), }
}

///|
pub fn Entity::with_placement(
  self : Entity,
  placement : @grid.CellPlacement?,
) -> Entity {
  { ..self, placement, }
}

///|
#derive(Eq, Debug)
pub struct Relationship {
  id : String
  left : String
  right : String
  left_cardinality : Cardinality
  right_cardinality : Cardinality
  identifying : Bool
  label : String
  origin : @flowchart.SourceBinding?
}

///|
pub extend Relationship with Eq::{equal, not_equal}

///|
pub extend Relationship with @debug.Debug::{to_repr}

///|
pub fn Relationship::new(
  id : String,
  left : String,
  right : String,
  left_cardinality~ : Cardinality = ExactlyOne,
  right_cardinality~ : Cardinality = ZeroOrMore,
  identifying~ : Bool = true,
  label~ : String = "",
  origin? : @flowchart.SourceBinding,
) -> Relationship {
  {
    id,
    left,
    right,
    left_cardinality,
    right_cardinality,
    identifying,
    label,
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
pub struct ErDiagram {
  id : String
  direction : @flowchart.Direction
  entities : ReadOnlyArray[Entity]
  relationships : ReadOnlyArray[Relationship]
  title : String?
  accessibility_title : String?
  accessibility_description : String?
  grid : @grid.GridSpec?
}

///|
pub extend ErDiagram with Eq::{equal, not_equal}

///|
pub extend ErDiagram with @debug.Debug::{to_repr}

///|
pub fn ErDiagram::new(
  id : String,
  entities : ArrayView[Entity],
  relationships : ArrayView[Relationship],
  direction~ : @flowchart.Direction = TB,
  title? : String,
  accessibility_title? : String,
  accessibility_description? : String,
  grid? : @grid.GridSpec,
) -> ErDiagram {
  {
    id,
    direction,
    entities: ReadOnlyArray::from_iter(entities.iter()),
    relationships: ReadOnlyArray::from_iter(relationships.iter()),
    title,
    accessibility_title,
    accessibility_description,
    grid,
  }
}

///|
pub fn ErDiagram::with_entities(
  self : ErDiagram,
  entities : ArrayView[Entity],
) -> ErDiagram {
  { ..self, entities: ReadOnlyArray::from_iter(entities.iter()), }
}

///|
pub fn ErDiagram::with_relationships(
  self : ErDiagram,
  relationships : ArrayView[Relationship],
) -> ErDiagram {
  { ..self, relationships: ReadOnlyArray::from_iter(relationships.iter()), }
}

///|
pub fn ErDiagram::with_grid(
  self : ErDiagram,
  grid : @grid.GridSpec?,
) -> ErDiagram {
  { ..self, grid, }
}

///|
/// Bounded structural validation for an Entity Relationship diagram.
pub fn validate(
  model : ErDiagram,
  entities_limit~ : Int32 = 10000,
  relationships_limit~ : Int32 = 50000,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  if entities_limit <= 0 || relationships_limit <= 0 || work_limit <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "er/invalid-limits", "ER limits must be positive",
      ),
    ]
  }
  if model.entities.length() > entities_limit ||
    model.relationships.length() > relationships_limit {
    return [
      @diagrams.Diagnostic::error(
        "er/model-limit", "ER entity or relationship limit exceeded",
      ),
    ]
  }
  fn push_err(code : String, msg : String) {
    if out.length() < 256 {
      out.push(@diagrams.Diagnostic::error("er/" + code, msg))
    }
  }
  let ids : Map[String, Bool] = Map([])
  for e in model.entities {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if e.id.is_empty() || ids.contains(e.id) {
      push_err("duplicate-entity", "Duplicate or empty entity ID: " + e.id)
    } else {
      ids[e.id] = true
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
    if !ids.contains(r.left) {
      push_err("missing-entity", "Missing left entity: " + r.left)
    }
    if !ids.contains(r.right) {
      push_err("missing-entity", "Missing right entity: " + r.right)
    }
  }
  if model.grid is Some(spec) {
    let targets = ids.keys().to_array()
    let gl = @grid.Limits::new(cells=entities_limit, work=work_limit)
    for d in @grid.validate(spec, known_targets=targets[:], limits=gl) {
      if out.length() < 256 {
        out.push(d)
      }
    }
  }
  for e in model.entities {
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
