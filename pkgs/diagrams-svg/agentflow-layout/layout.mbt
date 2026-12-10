///|
#derive(Eq, Debug)
pub struct Limits {
  nodes : Int32
  edges : Int32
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
  edges~ : Int32 = 50000,
  depth~ : Int32 = 256,
  work~ : Int32 = 1000000,
  output_units~ : Int32 = 16777216,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  { nodes, edges, depth, work, output_units, width, height, minimum_approach, }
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
  edge : @model.Edge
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
  view : @model.AgentFlow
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
fn step_shape(kind : @model.StepKind) -> String {
  match kind {
    Input => "lean-r"
    Task => "rounded"
    Tool => "subroutine"
    Decision => "diamond"
    RefDoc => "doc"
    Unsupported(_) => "rect"
  }
}

///|
pub fn layout(
  view : @model.AgentFlow,
  limits~ : Limits = Limits::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> Result {
  let findings = @model.validate(
    view,
    nodes_limit=limits.nodes,
    edges_limit=limits.edges,
    depth_limit=limits.depth,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    return { geometry: None, diagnostics: findings, }
  }
  let flow_map : Map[String, @model.Flow] = Map([])
  for f in view.flows {
    flow_map[f.id] = f
  }
  fn flow_path(fid : String) -> Array[String] {
    let rev : Array[String] = []
    let mut cur : String? = Some(fid)
    let seen : Map[String, Bool] = Map([])
    while cur is Some(id) {
      if seen.contains(id) {
        break
      }
      seen[id] = true
      rev.push(id)
      cur = flow_map.get(id).bind(f => f.parent)
    }
    let ordered : Array[String] = []
    for i = rev.length() - 1; i >= 0; i = i - 1 {
      ordered.push(rev[i])
    }
    ordered
  }
  let groups = view.flows.map(f => {
    let label = match f.model {
      Some(m) if !m.is_empty() => "\{f.label} [\{m}]"
      _ => f.label
    }
    @flowchart.Group::new(
      f.id,
      label~,
      parent?=f.parent,
      expanded=f.expanded,
      placement?=f.placement,
    )
  })
  let nodes : Array[@flowchart.Node] = []
  for s in view.steps {
    let path = match s.flow {
      Some(fid) => flow_path(fid)
      None => []
    }
    nodes.push(
      @flowchart.Node::new(
        s.id,
        label=s.label,
        shape=step_shape(s.kind),
        groups=path[:],
        placement?=s.placement,
        origin?=s.origin,
      ),
    )
  }
  for c in view.connectors {
    let label = match c.protocol {
      Some(p) if !p.is_empty() => "\{c.label}\n<<\{p}>>"
      _ => c.label
    }
    nodes.push(
      @flowchart.Node::new(
        c.id,
        label~,
        shape="stadium",
        placement?=c.placement,
        origin?=c.origin,
      ),
    )
  }
  let edges = view.edges.map(e => {
    let (style, target_marker) : (@flowchart.LineStyle, @flowchart.Marker) = match
      e.kind {
      ConnectorBinding => (Dotted, None)
      Sequence | Branch => (Solid, Arrow)
    }
    @flowchart.Connection::new(
      e.id,
      e.source,
      e.target,
      label=e.label,
      style~,
      target_marker~,
      origin?=e.origin,
    )
  })
  let graph = @flowchart.Flowchart::new(
    view.id,
    nodes[:],
    edges[:],
    direction=view.direction,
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
      edges=limits.edges,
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
  let edge_by_id = Map(view.edges.map(e => (e.id, e)))
  let conns : Array[Connection] = []
  for c in g.connections {
    if edge_by_id.get(c.connection.id) is Some(edge) {
      conns.push({
        edge,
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
