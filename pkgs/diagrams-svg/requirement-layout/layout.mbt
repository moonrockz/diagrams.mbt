///|
#derive(Eq, Debug)
pub struct Limits {
  nodes : Int32
  relationships : Int32
  work : Int32
  output_units : Int32
  width : Int32
  height : Int32
  minimum_approach : Double
}

///|
pub fn Limits::new(
  nodes~ : Int32 = 10000,
  relationships~ : Int32 = 50000,
  work~ : Int32 = 1000000,
  output_units~ : Int32 = 16777216,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  { nodes, relationships, work, output_units, width, height, minimum_approach, }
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
  view : @model.RequirementDiagram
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
fn format_requirement_label(req : @model.Requirement) -> String {
  let out = StringBuilder()
  out.write_string("<<\{req.kind.stereotype()}>>\n")
  out.write_string(req.name)
  if req.req_id is Some(v) && !v.is_empty() {
    out.write_string("\nID: \{v}")
  }
  if req.text is Some(v) && !v.is_empty() {
    out.write_string("\nText: \{v}")
  }
  if req.risk is Some(r) {
    out.write_string("\nRisk: \{r.token()}")
  }
  if req.verify_method is Some(m) {
    out.write_string("\nVerify: \{m.token()}")
  }
  out.to_string()
}

///|
fn format_element_label(elem : @model.Element) -> String {
  let out = StringBuilder()
  out.write_string("<<Element>>\n")
  out.write_string(elem.name)
  if elem.element_type is Some(v) && !v.is_empty() {
    out.write_string("\nType: \{v}")
  }
  if elem.doc_ref is Some(v) && !v.is_empty() {
    out.write_string("\nDocRef: \{v}")
  }
  out.to_string()
}

///|
pub fn layout(
  view : @model.RequirementDiagram,
  limits~ : Limits = Limits::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> Result {
  let findings = @model.validate(
    view,
    nodes_limit=limits.nodes,
    relationships_limit=limits.relationships,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    return { geometry: None, diagnostics: findings, }
  }
  let nodes : Array[@flowchart.Node] = []
  for r in view.requirements {
    nodes.push(
      @flowchart.Node::new(
        r.id,
        label=format_requirement_label(r),
        shape="rect",
        placement?=r.placement,
        origin?=r.origin,
      ),
    )
  }
  for e in view.elements {
    nodes.push(
      @flowchart.Node::new(
        e.id,
        label=format_element_label(e),
        shape="rounded",
        placement?=e.placement,
        origin?=e.origin,
      ),
    )
  }
  let edges = view.relationships.map(rel => {
    @flowchart.Connection::new(
      rel.id,
      rel.source,
      rel.target,
      label="<<\{rel.kind.token()}>>",
      style=Dotted,
      target_marker=Arrow,
      origin?=rel.origin,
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
      nodes=limits.nodes,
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
