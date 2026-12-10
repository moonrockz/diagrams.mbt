///|
fn gitgraph_lane_family(lane : Int32) -> @theme.Family {
  match lane % 7 {
    0 => Backend
    1 => Frontend
    2 => Cloud
    3 => Database
    4 => Security
    5 => MessageBus
    _ => External
  }
}

///|
fn gitgraph_connector_path(
  points : ReadOnlyArray[@swimlane_layout.Point],
) -> String {
  let out = StringBuilder()
  for i, p in points {
    out.write_string(
      "\{if i == 0 { "M" } else { " L" }}\{@support.svg_number(p.x)} \{@support.svg_number(p.y)}",
    )
  }
  out.to_string()
}

///|
fn gitgraph_theme_css(palette : @theme.Palette) -> String {
  let bg = palette.bg.to_css()
  let arrow = palette.arrow.to_css()
  let text = palette.text.to_css()
  let muted = palette.muted.to_css()
  let tag_fill = palette.external.fill.to_css()
  let tag_stroke = palette.external.stroke.to_css()
  let out = StringBuilder()
  out.write_string(
    ".gg-bg{fill:\{bg};}.gg-rail{stroke:\{arrow};stroke-width:1.5;stroke-dasharray:4 4;opacity:0.45;}" +
    ".gg-pill-text{fill:\{text};font:600 12px/1.2 'Segoe UI',system-ui,sans-serif;}" +
    ".gg-commit-label{fill:\{muted};font:500 11px/1.2 ui-monospace,SFMono-Regular,monospace;}" +
    ".gg-tag-rect{fill:\{tag_fill};stroke:\{tag_stroke};stroke-width:1.2;}" +
    ".gg-tag-text{fill:\{text};font:600 10.5px/1.2 'Segoe UI',system-ui,sans-serif;}" +
    ".gg-edge{fill:none;stroke-width:3;stroke-linecap:round;stroke-linejoin:round;}" +
    ".gg-edge-cherry{stroke-dasharray:6 4;}" +
    ".gg-reverse-x{stroke:\{bg};stroke-width:2.2;stroke-linecap:round;}" +
    ".gg-hl-dot{fill:\{bg};}",
  )
  for lane in 0..<7 {
    let tone = palette.family(gitgraph_lane_family(lane))
    let fill = tone.fill.to_css()
    let stroke = tone.stroke.to_css()
    out.write_string(
      ".gg-lane-\{lane}-pill{fill:\{fill};stroke:\{stroke};stroke-width:1.5;}" +
      ".gg-lane-\{lane}-stroke{stroke:\{stroke};}" +
      ".gg-lane-\{lane}-node{fill:\{stroke};stroke:\{bg};stroke-width:2;}",
    )
  }
  out.to_string()
}

///|
fn paint_gitgraph(
  view : @gitgraph.GitGraph,
  theme : @theme.Theme,
  mode : Mode,
  id_prefix : String?,
  limits : @gitgraph_layout.Limits,
  geometry? : @gitgraph_layout.Geometry,
  overrides~ : Overrides = Overrides::none(),
  connectors~ : ConnectorOptions = ConnectorOptions::new(),
) -> @render.Rendered {
  if !connector_options_valid(connectors) {
    return @render.Rendered::failed("image/svg+xml", [
      @diagrams.Diagnostic::error(
        "connector/invalid-option", "Invalid connector options",
      ),
    ])
  }
  let limits = limits.with_minimum_approach(connectors.minimum_approach)
  let geometry = match geometry {
    Some(g) => g
    None => {
      let res = @gitgraph_layout.layout(view, limits~)
      guard res.geometry is Some(g) else {
        return @render.Rendered::failed("image/svg+xml", res.diagnostics[:])
      }
      g
    }
  }
  let css = match mode {
    Adaptive =>
      gitgraph_theme_css(theme.light) +
      "@media (prefers-color-scheme:dark){" +
      gitgraph_theme_css(theme.dark) +
      "}"
    Fixed(Dark) => gitgraph_theme_css(theme.dark)
    Fixed(Light) => gitgraph_theme_css(theme.light)
  }
  let children : Array[@writer.Node] = []
  let title_text = view.accessibility_title.unwrap_or(
    view.title.unwrap_or(view.id),
  )
  children.push(@writer.element("title", children=[@writer.text(title_text)]))
  if view.accessibility_description is Some(desc) {
    children.push(@writer.element("desc", children=[@writer.text(desc)]))
  }
  children.push(@writer.element("style", children=[@writer.text(css)]))
  children.push(
    @writer.element("rect", attrs=[
      ("class", "gg-bg"),
      ("x", "0"),
      ("y", "0"),
      ("width", geometry.width.to_string()),
      ("height", geometry.height.to_string()),
      ("rx", "6"),
    ]),
  )
  // Rails & branch pills
  let rail_nodes : Array[@writer.Node] = []
  for rail in geometry.rails {
    let lane_cls = rail.lane % 7
    rail_nodes.push(
      @writer.element("line", attrs=[
        ("class", "gg-rail"),
        ("x1", @support.svg_number(rail.start_x)),
        ("y1", @support.svg_number(rail.start_y)),
        ("x2", @support.svg_number(rail.end_x)),
        ("y2", @support.svg_number(rail.end_y)),
      ]),
    )
    rail_nodes.push(
      @writer.element(
        "g",
        attrs=[
          ("class", "gitgraph-branch"),
          ("data-gitgraph-id", rail.branch.id),
        ],
        children=[
          @writer.element("rect", attrs=[
            ("class", "gg-lane-\{lane_cls}-pill"),
            ("x", @support.svg_number(rail.pill_x)),
            ("y", @support.svg_number(rail.pill_y)),
            ("width", @support.svg_number(rail.pill_width)),
            ("height", @support.svg_number(rail.pill_height)),
            ("rx", "6"),
          ]),
          @writer.element(
            "text",
            attrs=[
              ("class", "gg-pill-text"),
              ("x", @support.svg_number(rail.pill_x + rail.pill_width / 2.0)),
              (
                "y",
                @support.svg_number(rail.pill_y + rail.pill_height / 2.0 + 4.0),
              ),
              ("text-anchor", "middle"),
            ],
            children=[@writer.text(rail.branch.name)],
          ),
        ],
      ),
    )
  }
  children.push(
    @writer.element(
      "g",
      attrs=[("class", "gitgraph-rails")],
      children=rail_nodes[:],
    ),
  )
  // Edges
  let edge_nodes : Array[@writer.Node] = []
  for conn in geometry.connectors {
    let lane_cls = conn.lane % 7
    let extra = if conn.edge.kind == CherryPick {
      " gg-edge-cherry"
    } else {
      ""
    }
    edge_nodes.push(
      @writer.element("path", attrs=[
        ("class", "gg-edge gg-lane-\{lane_cls}-stroke\{extra} gitgraph-edge"),
        ("data-edge-id", conn.edge.id),
        ("d", gitgraph_connector_path(conn.points)),
      ]),
    )
  }
  children.push(
    @writer.element(
      "g",
      attrs=[("class", "gitgraph-edges")],
      children=edge_nodes[:],
    ),
  )
  // Commits + labels + tags
  let commit_nodes : Array[@writer.Node] = []
  let anchor = match view.orientation {
    LR => "middle"
    TB | BT => "start"
  }
  for c in geometry.commits {
    let lane_cls = c.lane % 7
    let group_children : Array[@writer.Node] = []
    match c.commit.commit_type {
      Normal =>
        group_children.push(
          @writer.element("circle", attrs=[
            ("class", "gg-lane-\{lane_cls}-node"),
            ("cx", @support.svg_number(c.cx)),
            ("cy", @support.svg_number(c.cy)),
            ("r", @support.svg_number(c.radius)),
          ]),
        )
      Reverse => {
        group_children.push(
          @writer.element("circle", attrs=[
            ("class", "gg-lane-\{lane_cls}-node"),
            ("cx", @support.svg_number(c.cx)),
            ("cy", @support.svg_number(c.cy)),
            ("r", @support.svg_number(c.radius)),
          ]),
        )
        let d = c.radius * 0.45
        group_children.push(
          @writer.element("line", attrs=[
            ("class", "gg-reverse-x"),
            ("x1", @support.svg_number(c.cx - d)),
            ("y1", @support.svg_number(c.cy - d)),
            ("x2", @support.svg_number(c.cx + d)),
            ("y2", @support.svg_number(c.cy + d)),
          ]),
        )
        group_children.push(
          @writer.element("line", attrs=[
            ("class", "gg-reverse-x"),
            ("x1", @support.svg_number(c.cx + d)),
            ("y1", @support.svg_number(c.cy - d)),
            ("x2", @support.svg_number(c.cx - d)),
            ("y2", @support.svg_number(c.cy + d)),
          ]),
        )
      }
      Highlight => {
        let s = c.radius * 2.0
        group_children.push(
          @writer.element("rect", attrs=[
            ("class", "gg-lane-\{lane_cls}-node"),
            ("x", @support.svg_number(c.cx - c.radius)),
            ("y", @support.svg_number(c.cy - c.radius)),
            ("width", @support.svg_number(s)),
            ("height", @support.svg_number(s)),
            ("rx", "3"),
          ]),
        )
        group_children.push(
          @writer.element("circle", attrs=[
            ("class", "gg-hl-dot"),
            ("cx", @support.svg_number(c.cx)),
            ("cy", @support.svg_number(c.cy)),
            ("r", "3"),
          ]),
        )
      }
    }
    group_children.push(
      @writer.element(
        "text",
        attrs=[
          ("class", "gg-commit-label"),
          ("x", @support.svg_number(c.label_x)),
          ("y", @support.svg_number(c.label_y)),
          ("text-anchor", anchor),
        ],
        children=[@writer.text(c.commit.id)],
      ),
    )
    if c.commit.tag is Some(tag_text) && c.tag_box is Some(tb) {
      group_children.push(
        @writer.element("rect", attrs=[
          ("class", "gg-tag-rect"),
          ("x", @support.svg_number(tb.x)),
          ("y", @support.svg_number(tb.y)),
          ("width", @support.svg_number(tb.width)),
          ("height", @support.svg_number(tb.height)),
          ("rx", "4"),
        ]),
      )
      group_children.push(
        @writer.element(
          "text",
          attrs=[
            ("class", "gg-tag-text"),
            ("x", @support.svg_number(tb.x + tb.width / 2.0)),
            ("y", @support.svg_number(tb.y + tb.height / 2.0 + 3.5)),
            ("text-anchor", "middle"),
          ],
          children=[@writer.text(tag_text)],
        ),
      )
    }
    commit_nodes.push(
      @writer.element(
        "g",
        attrs=[("class", "gitgraph-commit"), ("data-gitgraph-id", c.commit.id)],
        children=group_children[:],
      ),
    )
  }
  children.push(
    @writer.element(
      "g",
      attrs=[("class", "gitgraph-commits")],
      children=commit_nodes[:],
    ),
  )
  let root = @writer.element(
    "svg",
    attrs=[
      ("xmlns", "http://www.w3.org/2000/svg"),
      ("viewBox", "0 0 \{geometry.width} \{geometry.height}"),
      ("width", geometry.width.to_string()),
      ("height", geometry.height.to_string()),
      ("role", "img"),
      ("data-diagram-kind", "gitgraph"),
    ],
    children=children[:],
  )
  let raw_svg = @writer.to_string(root)
  let prefix = match id_prefix {
    Some(p) => "gg-\{p}-"
    None => {
      let mut hash : UInt64 = 14695981039346656037
      for i in 0..<raw_svg.length() {
        hash = (hash ^ raw_svg.code_unit_at(i).to_int().to_uint64()) *
          10995981039346656037
      }
      "gg-\{hash.to_string(radix=16)}-"
    }
  }
  let output = @writer.to_string(scope_svg(root, prefix, theme, overrides~))
  if output.length() > limits.output_units {
    return @render.Rendered::failed("image/svg+xml", [
      @diagrams.Diagnostic::error(
        "gitgraph/render-limit", "GitGraph SVG exceeds output limit",
      ),
    ])
  }
  @render.Rendered::ok(output, "image/svg+xml")
}

///|
/// Render a standalone GitGraph diagram using the shared themes and connector options.
pub fn render_gitgraph(
  view : @gitgraph.GitGraph,
  theme~ : @theme.Theme = @theme.Theme::classic(),
  mode~ : Mode = Adaptive,
  id_prefix? : String,
  limits~ : @gitgraph_layout.Limits = @gitgraph_layout.Limits::new(),
  connectors~ : ConnectorOptions = ConnectorOptions::new(),
) -> @render.Rendered {
  paint_gitgraph(view, theme, mode, id_prefix, limits, connectors~)
}
