///|
/// Shared deterministic row-and-column grid layout engine with obstacle-aware
/// orthogonal routing for Flowchart, State, AgentFlow, ER and Requirement models.
#derive(Eq, Debug)
pub(all) struct Point {
  x : Double
  y : Double
}

///|
pub extend Point with Eq::{equal, not_equal}

///|
pub extend Point with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) struct Rect {
  x : Double
  y : Double
  width : Double
  height : Double
}

///|
pub extend Rect with Eq::{equal, not_equal}

///|
pub extend Rect with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Item {
  id : String
  width : Double
  height : Double
  placement : @grid.CellPlacement?
  heading_height : Double
  padding : Double
  children : ReadOnlyArray[Item]
  child_spec : @grid.GridSpec?
}

///|
pub extend Item with Eq::{equal, not_equal}

///|
pub extend Item with @debug.Debug::{to_repr}

///|
pub fn Item::new(
  id : String,
  width : Double,
  height : Double,
  placement? : @grid.CellPlacement,
  heading_height~ : Double = 0.0,
  padding~ : Double = 20.0,
  children~ : ArrayView[Item] = [],
  child_spec? : @grid.GridSpec,
) -> Item {
  {
    id,
    width,
    height,
    placement,
    heading_height,
    padding,
    children: ReadOnlyArray::from_iter(children.iter()),
    child_spec,
  }
}

///|
#derive(Eq, Debug)
pub struct Edge {
  id : String
  source : String
  target : String
  start_marker : Bool
  end_marker : Bool
  label_width : Double
  label_height : Double
}

///|
pub extend Edge with Eq::{equal, not_equal}

///|
pub extend Edge with @debug.Debug::{to_repr}

///|
pub fn Edge::new(
  id : String,
  source : String,
  target : String,
  start_marker~ : Bool = false,
  end_marker~ : Bool = true,
  label_width~ : Double = 0.0,
  label_height~ : Double = 0.0,
) -> Edge {
  { id, source, target, start_marker, end_marker, label_width, label_height, }
}

///|
#derive(Eq, Debug)
pub struct Scene {
  spec : @grid.GridSpec
  items : ReadOnlyArray[Item]
  edges : ReadOnlyArray[Edge]
  margin : Double
}

///|
pub extend Scene with Eq::{equal, not_equal}

///|
pub extend Scene with @debug.Debug::{to_repr}

///|
pub fn Scene::new(
  spec : @grid.GridSpec,
  items : ArrayView[Item],
  edges~ : ArrayView[Edge] = [],
  margin~ : Double = 28.0,
) -> Scene {
  {
    spec,
    items: ReadOnlyArray::from_iter(items.iter()),
    edges: ReadOnlyArray::from_iter(edges.iter()),
    margin,
  }
}

///|
#derive(Eq, Debug)
pub struct Limits {
  cells : Int32
  max_row : Int32
  max_column : Int32
  depth : Int32
  work : Int32
  width : Int32
  height : Int32
  minimum_approach : Double
}

///|
pub extend Limits with Eq::{equal, not_equal}

///|
pub extend Limits with @debug.Debug::{to_repr}

///|
pub fn Limits::new(
  cells~ : Int32 = 10000,
  max_row~ : Int32 = 1000,
  max_column~ : Int32 = 1000,
  depth~ : Int32 = 64,
  work~ : Int32 = 1000000,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  { cells, max_row, max_column, depth, work, width, height, minimum_approach, }
}

///|
pub fn Limits::with_minimum_approach(
  self : Limits,
  minimum_approach : Double,
) -> Limits {
  { ..self, minimum_approach, }
}

///|
#derive(Eq, Debug)
pub struct PlacedItem {
  id : String
  row : Int32
  column : Int32
  stack_index : Int32
  parent : String?
  box : Rect
  is_container : Bool
}

///|
pub extend PlacedItem with Eq::{equal, not_equal}

///|
pub extend PlacedItem with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct RoutedEdge {
  id : String
  source : String
  target : String
  points : ReadOnlyArray[Point]
  label_box : Rect?
}

///|
pub extend RoutedEdge with Eq::{equal, not_equal}

///|
pub extend RoutedEdge with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Geometry {
  items : ReadOnlyArray[PlacedItem]
  edges : ReadOnlyArray[RoutedEdge]
  width : Int32
  height : Int32
}

///|
pub extend Geometry with Eq::{equal, not_equal}

///|
pub extend Geometry with @debug.Debug::{to_repr}

///|
pub fn Geometry::item(self : Geometry, id : String) -> PlacedItem? {
  for item in self.items {
    if item.id == id {
      return Some(item)
    }
  }
  None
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
#derive(Eq, Debug)
pub struct Finding {
  rule : String
  identities : ReadOnlyArray[String]
  message : String
}

///|
pub extend Finding with Eq::{equal, not_equal}

///|
pub extend Finding with @debug.Debug::{to_repr}

///|
priv struct LocalPlacement {
  id : String
  row : Int32
  column : Int32
  stack_index : Int32
  parent : String?
  x : Double
  y : Double
  width : Double
  height : Double
  is_container : Bool
}

///|
priv struct SolvedGrid {
  width : Double
  height : Double
  entries : Array[LocalPlacement]
}

///|
priv struct WorkBudget {
  mut used : Int32
  limit : Int32
}

///|
fn WorkBudget::charge(self : WorkBudget, n : Int32) -> Bool {
  if n < 0 || n > self.limit - self.used {
    false
  } else {
    self.used += n
    true
  }
}

///|
fn ceil_sqrt(n : Int32) -> Int32 {
  if n <= 1 {
    return 1
  }
  let mut k = 1
  while k * k < n && k < 46340 {
    k += 1
  }
  k
}

///|
fn cell_key(row : Int32, col : Int32) -> String {
  "\{row}:\{col}"
}

///|
fn solve_flat_grid(
  spec : @grid.GridSpec,
  parent : String?,
  items : ReadOnlyArray[Item],
  measured : Map[String, (Double, Double, Bool)],
  limits : Limits,
  budget : WorkBudget,
) -> (SolvedGrid?, Array[@diagrams.Diagnostic]) {
  let diagnostics : Array[@diagrams.Diagnostic] = []
  let col_gap = spec.column_gap.unwrap_or(56.0)
  let row_gap = spec.row_gap.unwrap_or(44.0)
  let stack_gap = 18.0
  let count = items.length()
  if count == 0 {
    return (Some({ width: 0.0, height: 0.0, entries: [], }), diagnostics)
  }
  let default_cols = match spec.columns {
    Some(c) => c
    None => ceil_sqrt(count)
  }
  let effective_placements : Array[@grid.CellPlacement] = []
  let grid_limits = @grid.Limits::new(
    cells=limits.cells,
    max_row=limits.max_row,
    max_column=limits.max_column,
    depth=limits.depth,
    work=limits.work,
  )
  for item in items {
    if !budget.charge(1) {
      diagnostics.push(
        @diagrams.Diagnostic::error(
          "grid/work-limit", "Grid layout work limit exceeded",
        ),
      )
      return (None, diagnostics)
    }
    let merged = match (spec.placement(item.id), item.placement) {
      (Some(a), Some(b)) => a.merge(b)
      (None, Some(b)) => b
      (Some(a), None) => a
      (None, None) => @grid.CellPlacement::new()
    }
    for d in @grid.validate_placement(item.id, merged, limits=grid_limits) {
      diagnostics.push(d)
    }
    effective_placements.push(merged)
  }
  if !diagnostics.is_empty() {
    return (None, diagnostics)
  }
  let assigned_row : Array[Int32] = Array::make(count, 0)
  let assigned_col : Array[Int32] = Array::make(count, 0)
  let occupied : Map[String, Bool] = Map([])
  // Phase 1: Both row and column pinned
  for i in 0..<count {
    let p = effective_placements[i]
    if p.row is Some(r) && p.column is Some(c) {
      assigned_row[i] = r
      assigned_col[i] = c
      occupied[cell_key(r, c)] = true
    }
  }
  // Phase 2: Only row pinned -> first open column in that row
  for i in 0..<count {
    let p = effective_placements[i]
    if p.row is Some(r) && p.column == None {
      let mut c = 1
      while occupied.contains(cell_key(r, c)) {
        if !budget.charge(1) {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "grid/work-limit", "Grid layout work limit exceeded",
            ),
          )
          return (None, diagnostics)
        }
        c += 1
        if c > limits.max_column {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "grid/coordinate-limit",
              "Grid column placement for '\{items[i].id}' exceeds limit \{limits.max_column}",
            ),
          )
          return (None, diagnostics)
        }
      }
      assigned_row[i] = r
      assigned_col[i] = c
      occupied[cell_key(r, c)] = true
    }
  }
  // Phase 3: Only column pinned -> first open row in that column
  for i in 0..<count {
    let p = effective_placements[i]
    if p.row == None && p.column is Some(c) {
      let mut r = 1
      while occupied.contains(cell_key(r, c)) {
        if !budget.charge(1) {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "grid/work-limit", "Grid layout work limit exceeded",
            ),
          )
          return (None, diagnostics)
        }
        r += 1
        if r > limits.max_row {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "grid/coordinate-limit",
              "Grid row placement for '\{items[i].id}' exceeds limit \{limits.max_row}",
            ),
          )
          return (None, diagnostics)
        }
      }
      assigned_row[i] = r
      assigned_col[i] = c
      occupied[cell_key(r, c)] = true
    }
  }
  // Phase 4: Unconstrained -> row-major open cell using default_cols
  let mut scan_r = 1
  let mut scan_c = 1
  for i in 0..<count {
    let p = effective_placements[i]
    if p.row == None && p.column == None {
      while occupied.contains(cell_key(scan_r, scan_c)) {
        if !budget.charge(1) {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "grid/work-limit", "Grid layout work limit exceeded",
            ),
          )
          return (None, diagnostics)
        }
        scan_c += 1
        if scan_c > default_cols {
          scan_c = 1
          scan_r += 1
          if scan_r > limits.max_row {
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/coordinate-limit",
                "Auto-placed grid row exceeds limit \{limits.max_row}",
              ),
            )
            return (None, diagnostics)
          }
        }
      }
      assigned_row[i] = scan_r
      assigned_col[i] = scan_c
      occupied[cell_key(scan_r, scan_c)] = true
    }
  }
  // Group items by sparse (row, col) cell in declaration order
  let cell_items : Map[String, Array[Int32]] = Map([])
  let row_set : Map[Int32, Bool] = Map([])
  let col_set : Map[Int32, Bool] = Map([])
  for i in 0..<count {
    let r = assigned_row[i]
    let c = assigned_col[i]
    row_set[r] = true
    col_set[c] = true
    let key = cell_key(r, c)
    match cell_items.get(key) {
      Some(list) => list.push(i)
      None => cell_items[key] = [i]
    }
  }
  let rows = row_set.keys().to_array()
  rows.sort()
  let cols = col_set.keys().to_array()
  cols.sort()
  // Measure each sparse row and column track
  let row_heights : Map[Int32, Double] = Map([])
  let col_widths : Map[Int32, Double] = Map([])
  for r in rows {
    row_heights[r] = 0.0
  }
  for c in cols {
    col_widths[c] = 0.0
  }
  let cell_sizes : Map[String, (Double, Double)] = Map([])
  for entry in cell_items {
    let (key, indices) = entry
    let mut cell_w = 0.0
    let mut cell_h = 0.0
    for k, idx in indices {
      let (w, h, _) = measured[items[idx].id]
      if w > cell_w {
        cell_w = w
      }
      cell_h += h
      if k > 0 {
        cell_h += stack_gap
      }
    }
    cell_sizes[key] = (cell_w, cell_h)
    let r = assigned_row[indices[0]]
    let c = assigned_col[indices[0]]
    if cell_w > col_widths[c] {
      col_widths[c] = cell_w
    }
    if cell_h > row_heights[r] {
      row_heights[r] = cell_h
    }
  }
  // Compute track offsets
  let col_x : Map[Int32, Double] = Map([])
  let mut cursor_x = 0.0
  for idx, c in cols {
    if idx > 0 {
      cursor_x += col_gap
    }
    col_x[c] = cursor_x
    cursor_x += col_widths[c]
  }
  let row_y : Map[Int32, Double] = Map([])
  let mut cursor_y = 0.0
  for idx, r in rows {
    if idx > 0 {
      cursor_y += row_gap
    }
    row_y[r] = cursor_y
    cursor_y += row_heights[r]
  }
  // Compute exact item coordinates inside each cell (vertical stack + alignment)
  let entries : Array[LocalPlacement] = []
  let cell_cursor_y : Map[String, Double] = Map([])
  let cell_stack_idx : Map[String, Int32] = Map([])
  for i in 0..<count {
    let item = items[i]
    let r = assigned_row[i]
    let c = assigned_col[i]
    let key = cell_key(r, c)
    let (w, h, is_container) = measured[item.id]
    let (cell_w, cell_h) = cell_sizes[key]
    let track_w = col_widths[c]
    let track_h = row_heights[r]
    let p = effective_placements[i]
    let h_align = p.horizontal_align.unwrap_or(Center)
    let v_align = p.vertical_align.unwrap_or(Center)
    let base_y = match cell_cursor_y.get(key) {
      Some(y) => y
      None => {
        let offset = match v_align {
          Start => 0.0
          Center => (track_h - cell_h) * 0.5
          End => track_h - cell_h
        }
        row_y[r] + offset
      }
    }
    let stack_index = cell_stack_idx.get(key).unwrap_or(0)
    let x_offset = match h_align {
      Start => 0.0
      Center => (track_w - w) * 0.5
      End => track_w - w
    }
    let _ = cell_w
    entries.push({
      id: item.id,
      row: r,
      column: c,
      stack_index,
      parent,
      x: col_x[c] + x_offset,
      y: base_y,
      width: w,
      height: h,
      is_container,
    })
    cell_cursor_y[key] = base_y + h + stack_gap
    cell_stack_idx[key] = stack_index + 1
  }
  (Some({ width: cursor_x, height: cursor_y, entries, }), diagnostics)
}

///|
fn segment_hits_rect(a : Point, b : Point, rect : Rect, pad : Double) -> Bool {
  let rx0 = rect.x - pad
  let ry0 = rect.y - pad
  let rx1 = rect.x + rect.width + pad
  let ry1 = rect.y + rect.height + pad
  if (a.x - b.x).abs() < 0.001 {
    let x = a.x
    if x <= rx0 || x >= rx1 {
      return false
    }
    let y0 = a.y.min(b.y)
    let y1 = a.y.max(b.y)
    y1 > ry0 && y0 < ry1
  } else {
    let y = a.y
    if y <= ry0 || y >= ry1 {
      return false
    }
    let x0 = a.x.min(b.x)
    let x1 = a.x.max(b.x)
    x1 > rx0 && x0 < rx1
  }
}

///|
fn compress_orthogonal(points : Array[Point]) -> Array[Point] {
  let out : Array[Point] = []
  for p in points {
    if out.length() > 0 {
      let last = out[out.length() - 1]
      if (last.x - p.x).abs() < 0.001 && (last.y - p.y).abs() < 0.001 {
        continue
      }
    }
    if out.length() >= 2 {
      let a = out[out.length() - 2]
      let b = out[out.length() - 1]
      let same_x = (a.x - b.x).abs() < 0.001 && (b.x - p.x).abs() < 0.001
      let same_y = (a.y - b.y).abs() < 0.001 && (b.y - p.y).abs() < 0.001
      if same_x || same_y {
        out[out.length() - 1] = p
        continue
      }
    }
    out.push(p)
  }
  out
}

///|
fn side_anchor(rect : Rect, side : Int32, fraction : Double) -> Point {
  match side {
    0 => { x: rect.x + rect.width * fraction, y: rect.y, } // Top
    1 => { x: rect.x + rect.width, y: rect.y + rect.height * fraction, } // Right
    2 => { x: rect.x + rect.width * fraction, y: rect.y + rect.height, } // Bottom
    _ => { x: rect.x, y: rect.y + rect.height * fraction, } // Left
  }
}

///|
fn side_approach(anchor : Point, side : Int32, dist : Double) -> Point {
  match side {
    0 => { x: anchor.x, y: anchor.y - dist, }
    1 => { x: anchor.x + dist, y: anchor.y, }
    2 => { x: anchor.x, y: anchor.y + dist, }
    _ => { x: anchor.x - dist, y: anchor.y, }
  }
}

///|
fn choose_sides(src : Rect, dst : Rect) -> (Int32, Int32) {
  let scx = src.x + src.width * 0.5
  let scy = src.y + src.height * 0.5
  let dcx = dst.x + dst.width * 0.5
  let dcy = dst.y + dst.height * 0.5
  let dx = dcx - scx
  let dy = dcy - scy
  if dx.abs() >= dy.abs() {
    if dx >= 0.0 {
      (1, 3) // Right -> Left
    } else {
      (3, 1) // Left -> Right
    }
  } else if dy >= 0.0 {
    (2, 0) // Bottom -> Top
  } else {
    (0, 2) // Top -> Bottom
  }
}

///|
fn unique_sorted_coords(values : Array[Double]) -> Array[Double] {
  values.sort()
  let out : Array[Double] = []
  for v in values {
    if out.is_empty() || (v - out[out.length() - 1]).abs() > 0.5 {
      out.push(v)
    }
  }
  out
}

///|
fn route_orthogonal(
  edge : Edge,
  src : Rect,
  dst : Rect,
  src_side : Int32,
  dst_side : Int32,
  src_frac : Double,
  dst_frac : Double,
  obstacles : Array[Rect],
  min_approach : Double,
  margin : Double,
  canvas_w : Double,
  canvas_h : Double,
  budget : WorkBudget,
) -> (Array[Point], Bool) {
  let start = side_anchor(src, src_side, src_frac)
  let end = side_anchor(dst, dst_side, dst_frac)
  if edge.source == edge.target {
    let loop_d = min_approach.max(24.0)
    let s1 = side_anchor(src, 1, 0.35)
    let e1 = side_anchor(src, 2, 0.65)
    let p1 : Point = { x: s1.x + loop_d, y: s1.y, }
    let p2 : Point = { x: s1.x + loop_d, y: e1.y + loop_d, }
    let p3 : Point = { x: e1.x, y: e1.y + loop_d, }
    return (compress_orthogonal([s1, p1, p2, p3, e1]), true)
  }
  let approach = min_approach.max(14.0)
  let p_start = side_approach(start, src_side, approach)
  let p_end = side_approach(end, dst_side, approach)
  // Fast path: clean direct or L/Z path with no obstacle hits
  fn path_clear(pts : Array[Point]) -> Bool {
    for i in 0..<(pts.length() - 1) {
      let a = pts[i]
      let b = pts[i + 1]
      for obs in obstacles {
        if segment_hits_rect(a, b, obs, 4.0) {
          return false
        }
      }
    }
    true
  }
  let mid_x = (p_start.x + p_end.x) * 0.5
  let mid_y = (p_start.y + p_end.y) * 0.5
  let quick_candidates : Array[Array[Point]] = [
    compress_orthogonal([
      start,
      p_start,
      { x: mid_x, y: p_start.y, },
      { x: mid_x, y: p_end.y, },
      p_end,
      end,
    ]),
    compress_orthogonal([
      start,
      p_start,
      { x: p_start.x, y: mid_y, },
      { x: p_end.x, y: mid_y, },
      p_end,
      end,
    ]),
    compress_orthogonal([
      start,
      p_start,
      { x: p_end.x, y: p_start.y, },
      p_end,
      end,
    ]),
    compress_orthogonal([
      start,
      p_start,
      { x: p_start.x, y: p_end.y, },
      p_end,
      end,
    ]),
  ]
  for cand in quick_candidates {
    if !budget.charge(obstacles.length() + 4) {
      return ([], false)
    }
    if path_clear(cand) {
      return (cand, true)
    }
  }
  // Obstacle-aware orthogonal visibility grid Dijkstra
  let xs_raw : Array[Double] = [
    margin * 0.5,
    canvas_w - margin * 0.5,
    p_start.x,
    p_end.x,
    mid_x,
  ]
  let ys_raw : Array[Double] = [
    margin * 0.5,
    canvas_h - margin * 0.5,
    p_start.y,
    p_end.y,
    mid_y,
  ]
  let pad = 14.0
  for obs in obstacles {
    xs_raw.push((obs.x - pad).max(4.0))
    xs_raw.push(obs.x + obs.width + pad)
    ys_raw.push((obs.y - pad).max(4.0))
    ys_raw.push(obs.y + obs.height + pad)
  }
  xs_raw.push((src.x - pad).max(4.0))
  xs_raw.push(src.x + src.width + pad)
  ys_raw.push((src.y - pad).max(4.0))
  ys_raw.push(src.y + src.height + pad)
  xs_raw.push((dst.x - pad).max(4.0))
  xs_raw.push(dst.x + dst.width + pad)
  ys_raw.push((dst.y - pad).max(4.0))
  ys_raw.push(dst.y + dst.height + pad)
  let xs = unique_sorted_coords(xs_raw)
  let ys = unique_sorted_coords(ys_raw)
  let nx = xs.length()
  let ny = ys.length()
  fn closest_idx(arr : Array[Double], v : Double) -> Int32 {
    let mut best = 0
    let mut best_d = (arr[0] - v).abs()
    for i in 1..<arr.length() {
      let d = (arr[i] - v).abs()
      if d < best_d {
        best = i
        best_d = d
      }
    }
    best
  }
  let sx = closest_idx(xs, p_start.x)
  let sy = closest_idx(ys, p_start.y)
  let ex = closest_idx(xs, p_end.x)
  let ey = closest_idx(ys, p_end.y)
  let total_nodes = nx * ny * 2 // 2 orientations: 0=horizontal, 1=vertical
  if total_nodes > 40000 || !budget.charge(total_nodes) {
    // Fallback to outer-corridor detour around all obstacles
    let top_y = margin * 0.5
    let cand = compress_orthogonal([
      start,
      p_start,
      { x: p_start.x, y: top_y, },
      { x: p_end.x, y: top_y, },
      p_end,
      end,
    ])
    return (cand, true)
  }
  let inf = 1.0e18
  let dist : Array[Double] = Array::make(total_nodes, inf)
  let prev : Array[Int32] = Array::make(total_nodes, -1)
  let visited : Array[Bool] = Array::make(total_nodes, false)
  fn node_id(ix : Int32, iy : Int32, dir : Int32) -> Int32 {
    (iy * nx + ix) * 2 + dir
  }
  let start_dir = if src_side == 1 || src_side == 3 { 0 } else { 1 }
  let s_id = node_id(sx, sy, start_dir)
  dist[s_id] = 0.0
  let s_alt = node_id(sx, sy, 1 - start_dir)
  dist[s_alt] = 20.0
  let open : Array[Int32] = [s_id, s_alt]
  let bend_penalty = 36.0
  while !open.is_empty() {
    if !budget.charge(1) {
      return ([], false)
    }
    let mut best_pos = 0
    let mut best_u = open[0]
    let mut best_cost = dist[best_u]
    for k in 1..<open.length() {
      let u = open[k]
      if dist[u] < best_cost {
        best_pos = k
        best_u = u
        best_cost = dist[u]
      }
    }
    let last_idx = open.length() - 1
    open[best_pos] = open[last_idx]
    open.pop() |> ignore
    if visited[best_u] {
      continue
    }
    visited[best_u] = true
    let u_dir = best_u % 2
    let u_cell = best_u / 2
    let ux = u_cell % nx
    let uy = u_cell / nx
    if ux == ex && uy == ey {
      // Reconstruct path
      let rev : Array[Point] = []
      let mut cur = best_u
      while cur >= 0 {
        let cell = cur / 2
        let cx = cell % nx
        let cy = cell / nx
        rev.push({ x: xs[cx], y: ys[cy], })
        cur = prev[cur]
      }
      let out : Array[Point] = [start, p_start]
      for k = rev.length() - 1; k >= 0; k = k - 1 {
        out.push(rev[k])
      }
      out.push(p_end)
      out.push(end)
      return (compress_orthogonal(out), true)
    }
    let cur_pt : Point = { x: xs[ux], y: ys[uy], }
    let neighbors : Array[(Int32, Int32, Int32)] = []
    if ux > 0 {
      neighbors.push((ux - 1, uy, 0))
    }
    if ux + 1 < nx {
      neighbors.push((ux + 1, uy, 0))
    }
    if uy > 0 {
      neighbors.push((ux, uy - 1, 1))
    }
    if uy + 1 < ny {
      neighbors.push((ux, uy + 1, 1))
    }
    for nb in neighbors {
      let (vx, vy, v_dir) = nb
      let v_id = node_id(vx, vy, v_dir)
      if visited[v_id] {
        continue
      }
      let nxt_pt : Point = { x: xs[vx], y: ys[vy], }
      let mut blocked = false
      for obs in obstacles {
        if segment_hits_rect(cur_pt, nxt_pt, obs, 3.0) {
          blocked = true
          break
        }
      }
      if blocked {
        continue
      }
      let step_len = (nxt_pt.x - cur_pt.x).abs() + (nxt_pt.y - cur_pt.y).abs()
      let extra = if v_dir == u_dir { 0.0 } else { bend_penalty }
      let alt = best_cost + step_len + extra
      if alt < dist[v_id] {
        dist[v_id] = alt
        prev[v_id] = best_u
        open.push(v_id)
      }
    }
  }
  // Safe outer fallback if enclosed
  let fallback = compress_orthogonal([
    start,
    p_start,
    { x: p_start.x, y: margin * 0.5, },
    { x: p_end.x, y: margin * 0.5, },
    p_end,
    end,
  ])
  (fallback, true)
}

///|
fn place_label(edge : Edge, points : Array[Point]) -> Rect? {
  if edge.label_width <= 0.0 || edge.label_height <= 0.0 || points.length() < 2 {
    return None
  }
  let mut best_i = 0
  let mut best_len = -1.0
  for i in 0..<(points.length() - 1) {
    let a = points[i]
    let b = points[i + 1]
    let len = (b.x - a.x).abs() + (b.y - a.y).abs()
    if len > best_len {
      best_len = len
      best_i = i
    }
  }
  let a = points[best_i]
  let b = points[best_i + 1]
  let mx = (a.x + b.x) * 0.5
  let my = (a.y + b.y) * 0.5
  Some({
    x: mx - edge.label_width * 0.5,
    y: my - edge.label_height * 0.5,
    width: edge.label_width,
    height: edge.label_height,
  })
}

///|
/// Compute deterministic grid layout geometry for a family-neutral scene.
pub fn layout(scene : Scene, limits~ : Limits = Limits::new()) -> Result {
  fn fail(code : String, message : String) -> Result {
    {
      geometry: None,
      diagnostics: [@diagrams.Diagnostic::error(code, message)],
    }
  }
  if limits.cells <= 0 ||
    limits.max_row <= 0 ||
    limits.max_column <= 0 ||
    limits.depth <= 0 ||
    limits.work <= 0 ||
    limits.width <= 0 ||
    limits.height <= 0 ||
    limits.minimum_approach.is_nan() ||
    limits.minimum_approach.is_inf() ||
    limits.minimum_approach < 0.0 {
    return fail("grid/invalid-limit", "Grid layout limits must be positive")
  }
  if scene.margin.is_nan() || scene.margin.is_inf() || scene.margin < 0.0 {
    return fail("grid/invalid-gap", "Grid margin must be non-negative")
  }
  let grid_limits = @grid.Limits::new(
    cells=limits.cells,
    max_row=limits.max_row,
    max_column=limits.max_column,
    depth=limits.depth,
    work=limits.work,
  )
  let spec_findings = @grid.validate(scene.spec, limits=grid_limits)
  if !spec_findings.is_empty() {
    return { geometry: None, diagnostics: spec_findings, }
  }
  let budget : WorkBudget = { used: 0, limit: limits.work, }
  // Iterative post-order traversal to collect and validate all items + depths
  let seen_ids : Map[String, Bool] = Map([])
  let all_containers : Array[(String, Item, Int32)] = []
  let stack : Array[(Item, Int32)] = []
  for i = scene.items.length() - 1; i >= 0; i = i - 1 {
    stack.push((scene.items[i], 1))
  }
  let mut total_items = 0
  while stack.pop() is Some((item, depth)) {
    if !budget.charge(1) {
      return fail("grid/work-limit", "Grid layout work limit exceeded")
    }
    if depth > limits.depth {
      return fail(
        "grid/depth-limit",
        "Grid container nesting depth exceeds limit \{limits.depth}",
      )
    }
    total_items += 1
    if total_items > limits.cells {
      return fail(
        "grid/cell-limit",
        "Grid item count exceeds limit \{limits.cells}",
      )
    }
    if seen_ids.contains(item.id) {
      return fail(
        "grid/duplicate-placement",
        "Duplicate grid item identifier '\{item.id}'",
      )
    }
    seen_ids[item.id] = true
    if !item.children.is_empty() {
      all_containers.push((item.id, item, depth))
      for i = item.children.length() - 1; i >= 0; i = i - 1 {
        stack.push((item.children[i], depth + 1))
      }
    }
  }
  // Measure leaf items first
  let measured : Map[String, (Double, Double, Bool)] = Map([])
  let leaf_stack : Array[Item] = []
  for item in scene.items {
    leaf_stack.push(item)
  }
  while leaf_stack.pop() is Some(item) {
    if item.children.is_empty() {
      measured[item.id] = (item.width.max(24.0), item.height.max(24.0), false)
    } else {
      for child in item.children {
        leaf_stack.push(child)
      }
    }
  }
  // Solve containers bottom-up (reverse depth order)
  all_containers.sort_by((a, b) => b.2 - a.2)
  let container_grids : Map[String, SolvedGrid] = Map([])
  for entry in all_containers {
    let (cid, container, _) = entry
    let c_spec = container.child_spec.unwrap_or(scene.spec)
    let (solved, diags) = solve_flat_grid(
      c_spec,
      Some(cid),
      container.children,
      measured,
      limits,
      budget,
    )
    guard solved is Some(sub) else {
      return { geometry: None, diagnostics: ReadOnlyArray::from_array(diags), }
    }
    container_grids[cid] = sub
    let pad = container.padding.max(8.0)
    let cw = container.width.max(sub.width + pad * 2.0)
    let ch = container.height.max(
      container.heading_height + sub.height + pad * 2.0,
    )
    measured[cid] = (cw, ch, true)
  }
  // Solve root grid
  let (root_opt, root_diags) = solve_flat_grid(
    scene.spec,
    None,
    scene.items,
    measured,
    limits,
    budget,
  )
  guard root_opt is Some(root_grid) else {
    return {
      geometry: None,
      diagnostics: ReadOnlyArray::from_array(root_diags),
    }
  }
  // Flatten top-down with absolute coordinates using an explicit queue
  let placed : Array[PlacedItem] = []
  let placed_by_id : Map[String, PlacedItem] = Map([])
  let item_by_id : Map[String, Item] = Map([])
  let index_stack : Array[Item] = []
  for item in scene.items {
    index_stack.push(item)
  }
  while index_stack.pop() is Some(item) {
    item_by_id[item.id] = item
    for child in item.children {
      index_stack.push(child)
    }
  }
  let flatten_stack : Array[(LocalPlacement, Double, Double)] = []
  for i = root_grid.entries.length() - 1; i >= 0; i = i - 1 {
    flatten_stack.push((root_grid.entries[i], scene.margin, scene.margin))
  }
  while flatten_stack.pop() is Some((loc, ox, oy)) {
    let abs_x = ox + loc.x
    let abs_y = oy + loc.y
    let p : PlacedItem = {
      id: loc.id,
      row: loc.row,
      column: loc.column,
      stack_index: loc.stack_index,
      parent: loc.parent,
      box: { x: abs_x, y: abs_y, width: loc.width, height: loc.height, },
      is_container: loc.is_container,
    }
    placed.push(p)
    placed_by_id[loc.id] = p
    if container_grids.get(loc.id) is Some(sub) {
      let item = item_by_id[loc.id]
      let pad = item.padding.max(8.0)
      let child_ox = abs_x + pad
      let child_oy = abs_y + item.heading_height + pad
      for i = sub.entries.length() - 1; i >= 0; i = i - 1 {
        flatten_stack.push((sub.entries[i], child_ox, child_oy))
      }
    }
  }
  let mut max_x = root_grid.width + scene.margin * 2.0
  let mut max_y = root_grid.height + scene.margin * 2.0
  // Precompute side attachment counts for even side distribution
  let edge_sides : Array[(Int32, Int32)] = []
  let side_totals : Map[String, Int32] = Map([])
  for edge in scene.edges {
    guard placed_by_id.get(edge.source) is Some(s_item) else {
      return fail(
        "grid/unknown-target",
        "Grid edge '\{edge.id}' names unknown source '\{edge.source}'",
      )
    }
    guard placed_by_id.get(edge.target) is Some(t_item) else {
      return fail(
        "grid/unknown-target",
        "Grid edge '\{edge.id}' names unknown target '\{edge.target}'",
      )
    }
    let (s_side, t_side) = choose_sides(s_item.box, t_item.box)
    edge_sides.push((s_side, t_side))
    let sk = "\{edge.source}:\{s_side}"
    let tk = "\{edge.target}:\{t_side}"
    side_totals[sk] = side_totals.get(sk).unwrap_or(0) + 1
    side_totals[tk] = side_totals.get(tk).unwrap_or(0) + 1
  }
  let side_used : Map[String, Int32] = Map([])
  let routed_edges : Array[RoutedEdge] = []
  for idx, edge in scene.edges {
    let s_item = placed_by_id[edge.source]
    let t_item = placed_by_id[edge.target]
    let (s_side, t_side) = edge_sides[idx]
    let sk = "\{edge.source}:\{s_side}"
    let tk = "\{edge.target}:\{t_side}"
    let s_rank = side_used.get(sk).unwrap_or(0)
    side_used[sk] = s_rank + 1
    let t_rank = side_used.get(tk).unwrap_or(0)
    side_used[tk] = t_rank + 1
    let s_frac = (s_rank + 1).to_double() / (side_totals[sk] + 1).to_double()
    let t_frac = (t_rank + 1).to_double() / (side_totals[tk] + 1).to_double()
    // Leaf items other than source and target are obstacles
    let obstacles : Array[Rect] = []
    for p in placed {
      if !p.is_container && p.id != edge.source && p.id != edge.target {
        obstacles.push(p.box)
      }
    }
    let (pts, ok) = route_orthogonal(
      edge,
      s_item.box,
      t_item.box,
      s_side,
      t_side,
      s_frac,
      t_frac,
      obstacles,
      limits.minimum_approach,
      scene.margin,
      max_x,
      max_y,
      budget,
    )
    if !ok {
      return fail("grid/work-limit", "Grid routing work limit exceeded")
    }
    for pt in pts {
      if pt.x + scene.margin > max_x {
        max_x = pt.x + scene.margin
      }
      if pt.y + scene.margin > max_y {
        max_y = pt.y + scene.margin
      }
    }
    let label_box = place_label(edge, pts)
    if label_box is Some(lb) {
      if lb.x + lb.width + scene.margin > max_x {
        max_x = lb.x + lb.width + scene.margin
      }
      if lb.y + lb.height + scene.margin > max_y {
        max_y = lb.y + lb.height + scene.margin
      }
    }
    routed_edges.push({
      id: edge.id,
      source: edge.source,
      target: edge.target,
      points: ReadOnlyArray::from_array(pts),
      label_box,
    })
  }
  let width = max_x.ceil().to_int()
  let height = max_y.ceil().to_int()
  if width > limits.width || height > limits.height {
    return fail(
      "grid/dimension-limit",
      "Grid dimensions \{width}x\{height} exceed limit \{limits.width}x\{limits.height}",
    )
  }
  {
    geometry: Some({
      items: ReadOnlyArray::from_array(placed),
      edges: ReadOnlyArray::from_array(routed_edges),
      width: width.max(1),
      height: height.max(1),
    }),
    diagnostics: [],
  }
}

///|
fn rects_overlap(a : Rect, b : Rect) -> Bool {
  a.x < b.x + b.width - 0.5 &&
  a.x + a.width > b.x + 0.5 &&
  a.y < b.y + b.height - 0.5 &&
  a.y + a.height > b.y + 0.5
}

///|
fn rect_contains(outer : Rect, inner : Rect) -> Bool {
  inner.x >= outer.x - 0.5 &&
  inner.y >= outer.y - 0.5 &&
  inner.x + inner.width <= outer.x + outer.width + 0.5 &&
  inner.y + inner.height <= outer.y + outer.height + 0.5
}

///|
/// Bounded legibility checker for grid layout geometry.
pub fn check(
  geometry : Geometry,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[Finding] {
  let findings : Array[Finding] = []
  let mut work = 0
  let by_id : Map[String, PlacedItem] = Map([])
  for item in geometry.items {
    by_id[item.id] = item
  }
  let viewport : Rect = {
    x: 0.0,
    y: 0.0,
    width: geometry.width.to_double(),
    height: geometry.height.to_double(),
  }
  // Check viewport containment and parent containment
  for item in geometry.items {
    work += 1
    if work > work_limit {
      findings.push({
        rule: "work-limit",
        identities: [],
        message: "Grid geometry check exceeded work limit",
      })
      return ReadOnlyArray::from_array(findings)
    }
    if !rect_contains(viewport, item.box) {
      findings.push({
        rule: "viewport",
        identities: [item.id],
        message: "Item '\{item.id}' extends outside the grid viewport",
      })
    }
    if item.parent is Some(pid) && by_id.get(pid) is Some(parent) {
      if !rect_contains(parent.box, item.box) {
        findings.push({
          rule: "containment",
          identities: [pid, item.id],
          message: "Item '\{item.id}' extends outside container '\{pid}'",
        })
      }
    }
  }
  // Check leaf-leaf overlaps
  let leaves = geometry.items.iter().filter(i => !i.is_container).to_array()
  for i in 0..<leaves.length() {
    for j in (i + 1)..<leaves.length() {
      work += 1
      if work > work_limit {
        findings.push({
          rule: "work-limit",
          identities: [],
          message: "Grid geometry check exceeded work limit",
        })
        return ReadOnlyArray::from_array(findings)
      }
      if rects_overlap(leaves[i].box, leaves[j].box) {
        findings.push({
          rule: "overlap",
          identities: [leaves[i].id, leaves[j].id],
          message: "Grid items '\{leaves[i].id}' and '\{leaves[j].id}' overlap",
        })
      }
    }
  }
  // Check edge routes do not pierce unrelated leaves
  for edge in geometry.edges {
    for i in 0..<(edge.points.length() - 1) {
      let a = edge.points[i]
      let b = edge.points[i + 1]
      for leaf in leaves {
        work += 1
        if work > work_limit {
          findings.push({
            rule: "work-limit",
            identities: [],
            message: "Grid geometry check exceeded work limit",
          })
          return ReadOnlyArray::from_array(findings)
        }
        if leaf.id == edge.source || leaf.id == edge.target {
          continue
        }
        if segment_hits_rect(a, b, leaf.box, 0.0) {
          findings.push({
            rule: "route-collision",
            identities: [edge.id, leaf.id],
            message: "Grid edge '\{edge.id}' intersects unrelated item '\{leaf.id}'",
          })
        }
      }
    }
  }
  ReadOnlyArray::from_array(findings)
}
