///|
#derive(Eq, Debug)
pub struct Limits {
  commits : Int32
  edges : Int32
  work : Int32
  output_units : Int32
  width : Int32
  height : Int32
  minimum_approach : Double
}

///|
pub fn Limits::new(
  commits~ : Int32 = 10000,
  edges~ : Int32 = 50000,
  work~ : Int32 = 1000000,
  output_units~ : Int32 = 16777216,
  width~ : Int32 = 1000000,
  height~ : Int32 = 1000000,
  minimum_approach~ : Double = 24.0,
) -> Limits {
  { commits, edges, work, output_units, width, height, minimum_approach, }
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
pub struct BranchRail {
  branch : @model.Branch
  lane : Int32
  start_x : Double
  start_y : Double
  end_x : Double
  end_y : Double
  pill_x : Double
  pill_y : Double
  pill_width : Double
  pill_height : Double
}

///|
pub extend BranchRail with Eq::{equal, not_equal}

///|
pub extend BranchRail with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct CommitNode {
  commit : @model.Commit
  lane : Int32
  cx : Double
  cy : Double
  radius : Double
  label_x : Double
  label_y : Double
  tag_box : @vector.Rect?
}

///|
pub extend CommitNode with Eq::{equal, not_equal}

///|
pub extend CommitNode with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Connector {
  edge : @model.Edge
  lane : Int32
  points : ReadOnlyArray[@vector.Point]
}

///|
pub extend Connector with Eq::{equal, not_equal}

///|
pub extend Connector with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Geometry {
  view : @model.GitGraph
  rails : ReadOnlyArray[BranchRail]
  commits : ReadOnlyArray[CommitNode]
  connectors : ReadOnlyArray[Connector]
  width : Int32
  height : Int32
}

///|
pub extend Geometry with Eq::{equal, not_equal}

///|
pub extend Geometry with @debug.Debug::{to_repr}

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
fn approx_text_width(text : String, char_w : Double) -> Double {
  text.length().to_double() * char_w
}

///|
/// Compute deterministic parallel-rail timeline geometry for `LR`, `TB`, and `BT` GitGraphs.
pub fn layout(
  view : @model.GitGraph,
  limits~ : Limits = Limits::new(),
) -> Result {
  let findings = @model.validate(
    view,
    commits_limit=limits.commits,
    edges_limit=limits.edges,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    return { geometry: None, diagnostics: findings, }
  }
  // Sort branches by explicit order, preserving authored order on ties.
  let indexed : Array[(Int32, Int32, @model.Branch)] = []
  for idx, b in view.branches {
    let ord = b.order.unwrap_or(100000 + idx)
    indexed.push((ord, idx, b))
  }
  indexed.sort_by((a, b) => {
    if a.0 != b.0 {
      a.0.compare(b.0)
    } else {
      a.1.compare(b.1)
    }
  })
  let branch_lane : Map[String, Int32] = Map([])
  for lane, item in indexed {
    branch_lane[item.2.id] = lane
  }
  let n_lanes = if indexed.is_empty() { 1 } else { indexed.length() }
  let n_commits = view.commits.length()
  let radius = 9.0
  let rails : Array[BranchRail] = []
  let commits : Array[CommitNode] = []
  let commit_pos : Map[String, (Double, Double, Int32)] = Map([])
  let mut total_w = 320.0
  let mut total_h = 160.0
  match view.orientation {
    LR => {
      let mut max_pill_w = 72.0
      for item in indexed {
        let w = approx_text_width(item.2.name, 8.0) + 24.0
        if w > max_pill_w {
          max_pill_w = w
        }
      }
      let pad_x = 24.0
      let pad_y = 56.0
      let lane_gap = 78.0
      let commit_gap = 92.0
      let pill_h = 28.0
      let rail_start_x = pad_x + max_pill_w + 24.0
      let first_cx = rail_start_x + 36.0
      let rail_end_x = if n_commits == 0 {
        first_cx + 80.0
      } else {
        first_cx + (n_commits - 1).to_double() * commit_gap + 56.0
      }
      for lane, item in indexed {
        let cy = pad_y + lane.to_double() * lane_gap
        let pw = approx_text_width(item.2.name, 8.0) + 24.0
        rails.push({
          branch: item.2,
          lane,
          start_x: rail_start_x,
          start_y: cy,
          end_x: rail_end_x,
          end_y: cy,
          pill_x: pad_x,
          pill_y: cy - pill_h / 2.0,
          pill_width: pw,
          pill_height: pill_h,
        })
      }
      for idx, c in view.commits {
        let lane = branch_lane.get(c.branch).unwrap_or(0)
        let cx = first_cx + idx.to_double() * commit_gap
        let cy = pad_y + lane.to_double() * lane_gap
        commit_pos[c.id] = (cx, cy, lane)
        let tag_box : @vector.Rect? = match c.tag {
          Some(t) if !t.is_empty() => {
            let tw = approx_text_width(t, 7.2) + 16.0
            let th = 20.0
            Some({
              x: cx - tw / 2.0,
              y: cy - radius - th - 8.0,
              width: tw,
              height: th,
            })
          }
          _ => None
        }
        commits.push({
          commit: c,
          lane,
          cx,
          cy,
          radius,
          label_x: cx,
          label_y: cy + radius + 16.0,
          tag_box,
        })
      }
      total_w = rail_end_x + 32.0
      total_h = pad_y + (n_lanes - 1).to_double() * lane_gap + 64.0
    }
    TB | BT => {
      let pad_x = 40.0
      let pad_y = 28.0
      let lane_gap = 136.0
      let commit_gap = 72.0
      let pill_h = 28.0
      let top_rail_y = pad_y + pill_h + 24.0
      let span_y = if n_commits == 0 {
        120.0
      } else {
        (n_commits - 1).to_double() * commit_gap + 72.0
      }
      let bottom_rail_y = top_rail_y + span_y
      let is_bt = view.orientation == BT
      for lane, item in indexed {
        let cx = pad_x + 56.0 + lane.to_double() * lane_gap
        let pw = approx_text_width(item.2.name, 8.0) + 22.0
        let pill_y = if is_bt { bottom_rail_y + 20.0 } else { pad_y }
        rails.push({
          branch: item.2,
          lane,
          start_x: cx,
          start_y: top_rail_y,
          end_x: cx,
          end_y: bottom_rail_y,
          pill_x: cx - pw / 2.0,
          pill_y,
          pill_width: pw,
          pill_height: pill_h,
        })
      }
      for idx, c in view.commits {
        let lane = branch_lane.get(c.branch).unwrap_or(0)
        let cx = pad_x + 56.0 + lane.to_double() * lane_gap
        let cy = if is_bt {
          bottom_rail_y - 36.0 - idx.to_double() * commit_gap
        } else {
          top_rail_y + 36.0 + idx.to_double() * commit_gap
        }
        commit_pos[c.id] = (cx, cy, lane)
        let tag_box : @vector.Rect? = match c.tag {
          Some(t) if !t.is_empty() => {
            let tw = approx_text_width(t, 7.2) + 16.0
            let th = 20.0
            Some({
              x: cx + radius + 12.0,
              y: cy - th - 2.0,
              width: tw,
              height: th,
            })
          }
          _ => None
        }
        commits.push({
          commit: c,
          lane,
          cx,
          cy,
          radius,
          label_x: cx + radius + 12.0,
          label_y: cy + 4.0,
          tag_box,
        })
      }
      total_w = pad_x + 56.0 + (n_lanes - 1).to_double() * lane_gap + 140.0
      total_h = if is_bt {
        bottom_rail_y + pill_h + 44.0
      } else {
        bottom_rail_y + 40.0
      }
    }
  }
  let connectors : Array[Connector] = []
  for e in view.edges {
    match (commit_pos.get(e.source), commit_pos.get(e.target)) {
      (Some((x1, y1, lane1)), Some((x2, y2, lane2))) => {
        let pts : Array[@vector.Point] = if lane1 == lane2 {
          [{ x: x1, y: y1, }, { x: x2, y: y2, }]
        } else {
          match view.orientation {
            LR =>
              if e.kind == Merge {
                [{ x: x1, y: y1, }, { x: x2, y: y1, }, { x: x2, y: y2, }]
              } else {
                [{ x: x1, y: y1, }, { x: x1, y: y2, }, { x: x2, y: y2, }]
              }
            TB | BT =>
              if e.kind == Merge {
                [{ x: x1, y: y1, }, { x: x1, y: y2, }, { x: x2, y: y2, }]
              } else {
                [{ x: x1, y: y1, }, { x: x2, y: y1, }, { x: x2, y: y2, }]
              }
          }
        }
        let color_lane = if e.kind == Merge { lane1 } else { lane2 }
        connectors.push({
          edge: e,
          lane: color_lane,
          points: ReadOnlyArray::from_array(pts),
        })
      }
      _ => ()
    }
  }
  // Expand bounds to include all branch pills, commit labels and tag boxes,
  // shifting geometry so nothing is clipped at negative coordinates.
  let mut min_x = 0.0
  let mut min_y = 0.0
  let mut max_x = total_w
  let mut max_y = total_h
  let margin = 16.0
  for r in rails {
    if r.pill_x - margin < min_x {
      min_x = r.pill_x - margin
    }
    if r.pill_y - margin < min_y {
      min_y = r.pill_y - margin
    }
    if r.pill_x + r.pill_width + margin > max_x {
      max_x = r.pill_x + r.pill_width + margin
    }
    if r.pill_y + r.pill_height + margin > max_y {
      max_y = r.pill_y + r.pill_height + margin
    }
    if r.end_x + margin > max_x {
      max_x = r.end_x + margin
    }
    if r.end_y + margin > max_y {
      max_y = r.end_y + margin
    }
  }
  for c in commits {
    let label_w = approx_text_width(c.commit.id, 7.0)
    let (lx0, lx1) = match view.orientation {
      LR => (c.label_x - label_w / 2.0, c.label_x + label_w / 2.0)
      TB | BT => (c.label_x, c.label_x + label_w)
    }
    if lx0 - margin < min_x {
      min_x = lx0 - margin
    }
    if lx1 + margin > max_x {
      max_x = lx1 + margin
    }
    if c.label_y + margin > max_y {
      max_y = c.label_y + margin
    }
    if c.cy - c.radius - margin < min_y {
      min_y = c.cy - c.radius - margin
    }
    if c.tag_box is Some(tb) {
      if tb.x - margin < min_x {
        min_x = tb.x - margin
      }
      if tb.y - margin < min_y {
        min_y = tb.y - margin
      }
      if tb.x + tb.width + margin > max_x {
        max_x = tb.x + tb.width + margin
      }
      if tb.y + tb.height + margin > max_y {
        max_y = tb.y + tb.height + margin
      }
    }
  }
  let dx = if min_x < 0.0 { -min_x } else { 0.0 }
  let dy = if min_y < 0.0 { -min_y } else { 0.0 }
  let final_rails = if dx == 0.0 && dy == 0.0 {
    rails
  } else {
    rails.map(r => {
      ..r,
      start_x: r.start_x + dx,
      start_y: r.start_y + dy,
      end_x: r.end_x + dx,
      end_y: r.end_y + dy,
      pill_x: r.pill_x + dx,
      pill_y: r.pill_y + dy,
    })
  }
  let final_commits = if dx == 0.0 && dy == 0.0 {
    commits
  } else {
    commits.map(c => {
      ..c,
      cx: c.cx + dx,
      cy: c.cy + dy,
      label_x: c.label_x + dx,
      label_y: c.label_y + dy,
      tag_box: c.tag_box.map(tb => { ..tb, x: tb.x + dx, y: tb.y + dy, }),
    })
  }
  let final_connectors = if dx == 0.0 && dy == 0.0 {
    connectors
  } else {
    connectors.map(conn => {
      ..conn,
      points: ReadOnlyArray::from_iter(
        conn.points.iter().map(p => { x: p.x + dx, y: p.y + dy, }),
      ),
    })
  }
  let w_int = (max_x + dx).ceil().to_int()
  let h_int = (max_y + dy).ceil().to_int()
  if w_int > limits.width || h_int > limits.height {
    return {
      geometry: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "gitgraph/layout-limit", "GitGraph layout exceeds dimension limits",
        ),
      ],
    }
  }
  {
    geometry: Some({
      view,
      rails: ReadOnlyArray::from_array(final_rails),
      commits: ReadOnlyArray::from_array(final_commits),
      connectors: ReadOnlyArray::from_array(final_connectors),
      width: w_int,
      height: h_int,
    }),
    diagnostics: [],
  }
}

///|
pub fn check(
  geometry : Geometry,
  _palette : @theme.Palette,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  ignore(work_limit)
  let out : Array[@diagrams.Diagnostic] = []
  if geometry.width <= 0 || geometry.height <= 0 {
    out.push(
      @diagrams.Diagnostic::error(
        "gitgraph/invalid-bounds", "GitGraph canvas dimensions must be positive",
      ),
    )
  }
  ReadOnlyArray::from_array(out)
}
