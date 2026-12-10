///|
#derive(Eq, Debug)
pub struct Limits {
  entities : Int32
  relationships : Int32
  work : Int32
  output_units : Int32
  width : Int32
  height : Int32
  minimum_approach : Double
}

///|
pub fn Limits::new(
  entities~ : Int32 = 10000,
  relationships~ : Int32 = 50000,
  work~ : Int32 = 1000000,
  output_units~ : Int32 = 16777216,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  {
    entities,
    relationships,
    work,
    output_units,
    width,
    height,
    minimum_approach,
  }
}

///|
pub fn Limits::with_minimum_approach(
  self : Limits,
  minimum_approach : Double,
) -> Limits {
  { ..self, minimum_approach, }
}

///|
pub extend Limits with Eq::{equal, not_equal}

///|
pub extend Limits with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Connection {
  relationship : @model.Relationship
  source : String
  target : String
  line : ReadOnlyArray[@vector.Point]
  label : @vector.Label?
}

///|
pub extend Connection with Eq::{equal, not_equal}

///|
pub extend Connection with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Geometry {
  view : @model.ErDiagram
  shapes : ReadOnlyArray[@vector.Shape]
  connections : ReadOnlyArray[Connection]
  width : Int32
  height : Int32
  priv graph : @graph.Geometry
}

///|
pub extend Geometry with Eq::{equal, not_equal}

///|
pub extend Geometry with @debug.Debug::{to_repr}

///|
pub fn Geometry::drawing(self : Geometry) -> @graph.Geometry {
  self.graph
}

///|
pub fn Geometry::drawing_result(self : Geometry) -> @vector.Result {
  self.graph.drawing_result()
}

///|
#derive(Eq, Debug)
pub struct Result {
  geometry : Geometry?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend Result with Eq::{equal, not_equal}

///|
pub extend Result with @debug.Debug::{to_repr}

///|
fn format_entity_label(entity : @model.Entity) -> String {
  let out = StringBuilder()
  out.write_string(entity.display_name())
  if !entity.attributes.is_empty() {
    out.write_string("\n────────")
    for attr in entity.attributes {
      out.write_string("\n")
      out.write_string(attr.type_name)
      out.write_string(" ")
      out.write_string(attr.name)
      if !attr.keys.is_empty() {
        out.write_string(" [")
        for idx, k in attr.keys {
          if idx > 0 {
            out.write_string(",")
          }
          out.write_string(k.token())
        }
        out.write_string("]")
      }
    }
  }
  out.to_string()
}

///|
fn format_rel_label(rel : @model.Relationship) -> String {
  let lc = rel.left_cardinality.short_label()
  let rc = rel.right_cardinality.short_label()
  if rel.label.is_empty() {
    "\{lc} : \{rc}"
  } else {
    "\{lc} \{rel.label} \{rc}"
  }
}

///|
pub fn layout(
  view : @model.ErDiagram,
  limits~ : Limits = Limits::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> Result {
  let findings = @model.validate(
    view,
    entities_limit=limits.entities,
    relationships_limit=limits.relationships,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    return { geometry: None, diagnostics: findings, }
  }
  let nodes = view.entities.map(e => {
    @flowchart.Node::new(
      e.id,
      label=format_entity_label(e),
      shape="rect",
      placement?=e.placement,
      origin?=e.origin,
    )
  })
  let edges = view.relationships.map(r => {
    let style : @flowchart.LineStyle = if r.identifying {
      Solid
    } else {
      Dotted
    }
    let src_marker : @flowchart.Marker = match r.left_cardinality {
      ZeroOrOne | ZeroOrMore => Circle
      ExactlyOne | OneOrMore => Cross
    }
    let dst_marker : @flowchart.Marker = match r.right_cardinality {
      ZeroOrOne | ZeroOrMore => Circle
      ExactlyOne | OneOrMore => Arrow
    }
    @flowchart.Connection::new(
      r.id,
      r.left,
      r.right,
      label=format_rel_label(r),
      style~,
      source_marker=src_marker,
      target_marker=dst_marker,
      origin?=r.origin,
    )
  })
  let graph = @flowchart.Flowchart::new(
    view.id,
    nodes[:],
    edges[:],
    direction=view.direction,
    title?=view.title,
    accessibility_title?=view.accessibility_title,
    accessibility_description?=view.accessibility_description,
    grid?=view.grid,
  )
  let res = @graph.layout(
    graph,
    limits=@graph.Limits::new(
      nodes=limits.entities,
      edges=limits.relationships,
      work=limits.work,
      output_units=limits.output_units,
      width=limits.width,
      height=limits.height,
      minimum_approach=limits.minimum_approach,
    ),
    grid_policy~,
  )
  guard res.geometry is Some(g) else {
    return { geometry: None, diagnostics: res.diagnostics, }
  }
  let rel_by_id = Map(view.relationships.map(r => (r.id, r)))
  let conns : Array[Connection] = []
  for c in g.connections {
    if rel_by_id.get(c.connection.id) is Some(relationship) {
      conns.push({
        relationship,
        source: c.source,
        target: c.target,
        line: c.line,
        label: c.label,
      })
    }
  }
  {
    geometry: Some({
      view,
      shapes: g.shapes,
      connections: ReadOnlyArray::from_array(conns),
      width: g.width,
      height: g.height,
      graph: g,
    }),
    diagnostics: res.diagnostics,
  }
}

///|
pub fn check(
  geometry : Geometry,
  palette : @theme.Palette,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@vector.Finding] {
  @graph.check(geometry.graph, palette, work_limit~)
}
