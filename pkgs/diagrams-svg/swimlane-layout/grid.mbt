///|
/// Grid layout adapter producing standard `swimlane-layout::Geometry` so
/// Flowchart, State and future families reuse all native shapes, labels,
/// collapsed boundaries, scene bindings and legibility checks.
fn grid_node_size(shape : String, label : String) -> (Double, Double) {
  let (tw, th) = if label.is_empty() { (28.0, 20.0) } else { measure(label) }
  match shape {
    "sm-circ" | "fr-circ" | "f-circ" | "cross-circ" => (24.0, 24.0)
    "diamond" | "choice" => {
      let side = (tw + 36.0).max(th + 28.0).max(68.0)
      (side * 1.25, side * 0.95)
    }
    "circle" | "doublecircle" => {
      let d = (tw + 28.0).max(th + 28.0).max(52.0)
      (d, d)
    }
    "fork" => ((tw + 40.0).max(88.0), 14.0)
    _ => ((tw + 32.0).max(84.0), (th + 22.0).max(40.0))
  }
}

///|
/// Lay out a swimlane/flowchart/state drawing view with the shared grid solver.
pub fn layout_grid(
  view : @model.Swimlane,
  spec : @grid.GridSpec,
  placements~ : ArrayView[(String, @grid.CellPlacement)] = [],
  limits~ : Limits = Limits::new(),
  flowchart~ : Bool = false,
) -> Result {
  let _ = flowchart
  let placement_map : Map[String, @grid.CellPlacement] = Map([])
  for entry in spec.placements {
    placement_map[entry.0] = entry.1
  }
  for entry in placements {
    placement_map[entry.0] = match placement_map.get(entry.0) {
      Some(prev) => prev.merge(entry.1)
      None => entry.1
    }
  }
  let group_by_id : Map[String, @model.Group] = Map([])
  for g in view.groups {
    group_by_id[g.id] = g
  }
  let node_by_id : Map[String, @model.Node] = Map([])
  for n in view.nodes {
    node_by_id[n.id] = n
  }
  // Collect visible direct children of each container (None = root)
  let child_groups : Map[String, Array[@model.Group]] = Map([])
  let root_groups : Array[@model.Group] = []
  fn group_hidden(id : String) -> Bool {
    let mut cur = group_by_id.get(id).bind(g => g.parent)
    let seen : Map[String, Bool] = Map([])
    while cur is Some(pid) {
      if seen.contains(pid) {
        return false
      }
      seen[pid] = true
      match group_by_id.get(pid) {
        Some(pg) => {
          if !pg.expanded {
            return true
          }
          cur = pg.parent
        }
        None => return false
      }
    }
    false
  }
  for g in view.groups {
    if group_hidden(g.id) {
      continue
    }
    match g.parent {
      Some(pid) if group_by_id.contains(pid) =>
        match child_groups.get(pid) {
          Some(list) => list.push(g)
          None => child_groups[pid] = [g]
        }
      _ => root_groups.push(g)
    }
  }
  let child_nodes : Map[String, Array[@model.Node]] = Map([])
  let root_nodes : Array[@model.Node] = []
  let redirect : Map[String, String] = Map([])
  for n in view.nodes {
    // Check collapsed ancestor group
    let mut collapsed_owner : String? = None
    for gid in n.groups {
      if group_by_id.get(gid) is Some(g) && !g.expanded {
        collapsed_owner = Some(gid)
        break
      }
    }
    if collapsed_owner is Some(cid) {
      redirect[n.id] = cid
      continue
    }
    match n.groups.last() {
      Some(pid) if group_by_id.contains(pid) =>
        match child_nodes.get(pid) {
          Some(list) => list.push(n)
          None => child_nodes[pid] = [n]
        }
      _ => root_nodes.push(n)
    }
  }
  // Build grid items bottom-up using an explicit stack for group depth ordering
  fn make_node_item(n : @model.Node) -> @grid_layout.Item {
    let label = project_label(n.label, n.label_kind)
    let (w, h) = grid_node_size(n.shape, label)
    @grid_layout.Item::new(n.id, w, h, placement?=placement_map.get(n.id))
  }
  fn build_group_item(g : @model.Group, depth : Int32) -> @grid_layout.Item {
    let header_text = plain_text(g.label)
    let (hw, hh) = if header_text.is_empty() {
      (60.0, 0.0)
    } else {
      let (w, h) = measure(header_text, weight=700)
      (w + 32.0, h + 18.0)
    }
    if !g.expanded || depth >= limits.depth {
      return @grid_layout.Item::new(
        g.id,
        hw.max(110.0),
        (hh + 24.0).max(48.0),
        placement?=placement_map.get(g.id),
      )
    }
    let kids : Array[@grid_layout.Item] = []
    if child_groups.get(g.id) is Some(gs) {
      for cg in gs {
        kids.push(build_group_item(cg, depth + 1))
      }
    }
    if child_nodes.get(g.id) is Some(ns) {
      for cn in ns {
        kids.push(make_node_item(cn))
      }
    }
    @grid_layout.Item::new(
      g.id,
      hw.max(120.0),
      (hh + 44.0).max(64.0),
      placement?=placement_map.get(g.id),
      heading_height=hh,
      padding=20.0,
      children=kids[:],
    )
  }
  let root_items : Array[@grid_layout.Item] = []
  for g in root_groups {
    root_items.push(build_group_item(g, 1))
  }
  for n in root_nodes {
    root_items.push(make_node_item(n))
  }
  let grid_edges : Array[@grid_layout.Edge] = []
  let active_conns : Array[(Int32, @model.Connection, String, String)] = []
  for idx, conn in view.connections {
    if conn.style == Invisible {
      continue
    }
    let src = redirect.get(conn.source).unwrap_or(conn.source)
    let dst = redirect.get(conn.target).unwrap_or(conn.target)
    let label = project_label(conn.label, conn.label_kind)
    let (lw, lh) = if label.is_empty() {
      (0.0, 0.0)
    } else {
      let (w, h) = measure(label)
      (w + 10.0, h + 4.0)
    }
    grid_edges.push(
      @grid_layout.Edge::new(
        conn.id,
        src,
        dst,
        start_marker=conn.source_marker != None,
        end_marker=conn.target_marker != None,
        label_width=lw,
        label_height=lh,
      ),
    )
    active_conns.push((idx, conn, src, dst))
  }
  let scene = @grid_layout.Scene::new(spec, root_items[:], edges=grid_edges[:])
  let g_limits = @grid_layout.Limits::new(
    cells=limits.nodes,
    depth=limits.depth,
    work=limits.work,
    minimum_approach=limits.minimum_approach,
  )
  let solved = @grid_layout.layout(scene, limits=g_limits)
  guard solved.geometry is Some(geom) else {
    return layout_failure(solved.diagnostics[:])
  }
  let shapes : Array[Shape] = []
  let mut shape_idx = 0
  for item in geom.items {
    let rect : Rect = {
      x: item.box.x,
      y: item.box.y,
      width: item.box.width,
      height: item.box.height,
    }
    if group_by_id.get(item.id) is Some(g) {
      shapes.push({
        id: g.id,
        index: shape_idx,
        kind: Group,
        shape: "group",
        box: rect,
        outline_box: rect,
        label: make_label(g.label, g.id, rect, true, None),
        parent: g.parent,
        lane: g.lane,
        expanded: g.expanded,
      })
      shape_idx += 1
    } else if node_by_id.get(item.id) is Some(n) {
      let text = project_label(n.label, n.label_kind)
      shapes.push({
        id: n.id,
        index: shape_idx,
        kind: Node,
        shape: n.shape,
        box: rect,
        outline_box: rect,
        label: make_label(text, n.id, rect, false, None),
        parent: n.groups.last(),
        lane: n.lane,
        expanded: true,
      })
      shape_idx += 1
    }
  }
  let connections : Array[Connection] = []
  for k, routed in geom.edges {
    let (idx, conn, src, dst) = active_conns[k]
    let line : Array[Point] = routed.points
      .iter()
      .map(p => ({ x: p.x, y: p.y, } : Point))
      .to_array()
    let label_text = project_label(conn.label, conn.label_kind)
    let label : Label? = match routed.label_box {
      Some(lb) if !label_text.is_empty() =>
        Some({
          text: label_text,
          box: { x: lb.x, y: lb.y, width: lb.width, height: lb.height, },
          size: 13.0,
          weight: 400,
          owner: conn.id,
          family: None,
        })
      _ => None
    }
    connections.push({
      connection: conn,
      index: idx,
      source: src,
      target: dst,
      line: ReadOnlyArray::from_array(line),
      label,
    })
  }
  {
    geometry: Some({
      view,
      shapes: ReadOnlyArray::from_array(shapes),
      connections: ReadOnlyArray::from_array(connections),
      width: geom.width,
      height: geom.height,
    }),
    diagnostics: [],
  }
}
