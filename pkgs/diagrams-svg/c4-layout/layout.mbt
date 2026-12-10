///|
#derive(Eq, Debug)
pub struct Limits {
  nodes : Int32
  relationships : Int32
  depth : Int32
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
  depth~ : Int32 = 256,
  work~ : Int32 = 1000000,
  output_units~ : Int32 = 16777216,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  {
    nodes,
    relationships,
    depth,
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
  view : @model.C4Diagram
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
fn element_shape(kind : @model.ElementKind) -> String {
  match kind {
    Person => "stadium"
    SystemDb | ContainerDb | ComponentDb => "cyl"
    SystemQueue | ContainerQueue | ComponentQueue => "h-cyl"
    DeploymentNode => "subroutine"
    System | Container | Component => "rounded"
  }
}

///|
fn format_element_card(elem : @model.Element) -> String {
  let out = StringBuilder()
  out.write_string(elem.label)
  let stereo = match elem.technology {
    Some(t) if !t.is_empty() => "[\{elem.kind.stereotype(elem.external)}: \{t}]"
    _ => "[\{elem.kind.stereotype(elem.external)}]"
  }
  out.write_string("\n")
  out.write_string(stereo)
  if elem.description is Some(d) && !d.is_empty() {
    out.write_string("\n")
    out.write_string(d)
  }
  out.to_string()
}

///|
fn format_rel_label(rel : @model.Relationship) -> String {
  let out = StringBuilder()
  if rel.index is Some(idx) && !idx.is_empty() {
    out.write_string("\{idx}. ")
  }
  out.write_string(rel.label)
  if rel.technology is Some(t) && !t.is_empty() {
    if !rel.label.is_empty() {
      out.write_string("\n")
    }
    out.write_string("[\{t}]")
  }
  out.to_string()
}

///|
pub fn layout(
  view : @model.C4Diagram,
  limits~ : Limits = Limits::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> Result {
  let findings = @model.validate(
    view,
    nodes_limit=limits.nodes,
    relationships_limit=limits.relationships,
    depth_limit=limits.depth,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    return { geometry: None, diagnostics: findings, }
  }
  let boundary_map : Map[String, @model.Boundary] = Map([])
  for b in view.boundaries {
    boundary_map[b.id] = b
  }
  fn boundary_path(bid : String) -> Array[String] {
    let rev : Array[String] = []
    let mut cur : String? = Some(bid)
    let seen : Map[String, Bool] = Map([])
    while cur is Some(id) {
      if seen.contains(id) {
        break
      }
      seen[id] = true
      rev.push(id)
      cur = boundary_map.get(id).bind(b => b.parent)
    }
    let ordered : Array[String] = []
    for i = rev.length() - 1; i >= 0; i = i - 1 {
      ordered.push(rev[i])
    }
    ordered
  }
  let groups = view.boundaries.map(b => {
    let tag = match b.boundary_type {
      Some(t) if !t.is_empty() => t
      _ => b.kind.stereotype()
    }
    @flowchart.Group::new(
      b.id,
      label="\{b.label} [\{tag}]",
      parent?=b.parent,
      expanded=b.expanded,
    )
  })
  let nodes = view.elements.map(e => {
    let path = match e.parent {
      Some(bid) => boundary_path(bid)
      None => []
    }
    @flowchart.Node::new(
      e.id,
      label=format_element_card(e),
      shape=element_shape(e.kind),
      groups=path[:],
      placement?=e.placement,
      origin?=e.origin,
    )
  })
  let edges = view.relationships.map(r => {
    let (src_marker, dst_marker) : (@flowchart.Marker, @flowchart.Marker) = match
      r.kind {
      BiRel => (Arrow, Arrow)
      RelBack => (Arrow, None)
      Rel | RelIndex => (None, Arrow)
    }
    @flowchart.Connection::new(
      r.id,
      r.source,
      r.target,
      label=format_rel_label(r),
      style=Solid,
      source_marker=src_marker,
      target_marker=dst_marker,
      origin?=r.origin,
    )
  })
  let graph = @flowchart.Flowchart::new(
    view.id,
    nodes[:],
    edges[:],
    direction=TB,
    groups=groups[:],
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
      depth=limits.depth,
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
