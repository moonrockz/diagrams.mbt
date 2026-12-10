///|
test "frozen mermaid 12.4.1 grid corpus parses, lays out and renders cleanly" {
  let fixtures : Array[(String, String)] = [
    (
      "flowchart-inline-grid",
      (
        #|---
        #|config:
        #|  layout: grid
        #|  grid:
        #|    columns: 2
        #|    curve: rounded
        #|    edgeCornerRadius: 10
        #|    lineHops: arc
        #|---
        #|flowchart TB
        #|  A@{ row: 1, column: 1 } --> B@{ row: 1, column: 2 }
        #|  B --> C@{ row: 2, column: 2 }
        #|
      ),
    ),
    (
      "flowchart-shared-cell-and-subgraph",
      (
        #|---
        #|config:
        #|  layout: grid
        #|  grid:
        #|    columnGap: 48
        #|    rowGap: 36
        #|    lineHops: gap
        #|---
        #|flowchart TB
        #|  A@{ row: 1, column: 1 } --> B@{ row: 1, column: 1 }
        #|  subgraph Box[Sub Grid]
        #|    C@{ row: 1, column: 1 } --> D@{ row: 1, column: 2 }
        #|  end
        #|  B --> C
        #|
      ),
    ),
    (
      "flowchart-obstacle-detour-gap",
      (
        #|---
        #|config:
        #|  layout: grid
        #|  grid:
        #|    curve: linear
        #|    lineHops: false
        #|---
        #|flowchart LR
        #|  A@{ row: 1, column: 1 } --> C@{ row: 1, column: 3 }
        #|  B@{ row: 1, column: 2 }
        #|
      ),
    ),
    (
      "state-frontmatter-map-grid",
      (
        #|---
        #|config:
        #|  layout: grid
        #|  grid:
        #|    placements:
        #|      Idle: { row: 1, column: 1 }
        #|      Running: { row: 1, column: 2 }
        #|      Done: { row: 2, column: 2 }
        #|---
        #|stateDiagram-v2
        #|  Idle --> Running : start
        #|  Running --> Done : complete
        #|
      ),
    ),
    (
      "state-frontmatter-sequence-grid",
      (
        #|---
        #|config:
        #|  layout: grid
        #|  grid:
        #|    columns: 2
        #|    lineHops: gap
        #|    placements:
        #|      - id: Draft
        #|        row: 1
        #|        column: 1
        #|      - id: Review
        #|        row: 1
        #|        column: 2
        #|      - id: Published
        #|        row: 2
        #|        column: 1
        #|---
        #|stateDiagram-v2
        #|  Draft --> Review
        #|  Review --> Published
        #|
      ),
    ),
  ]
  for entry in fixtures {
    let (name, src) = entry
    let rendered = @mermaid.render_svg(src)
    assert_true(
      rendered.output is Some(_),
      msg="Fixture \{name} failed to render (\{rendered.diagnostics.length()} diagnostics)",
    )
    let svg = rendered.output.unwrap()
    assert_true(svg.contains("<svg"), msg="Fixture \{name} missing <svg>")
    let ignored = @mermaid.render_svg(
      src,
      renderer=@svg.SvgRenderer::new(grid_policy=@grid.GridPolicy::Ignore),
    )
    assert_true(ignored.output is Some(_))
  }
}

///|
test "grid-layout direct geometry check passes on multi-row crossing scene" {
  let spec = @grid.GridSpec::new(columns=2, placements=[
    ("N1", @grid.CellPlacement::new(row=1, column=1)),
    ("N2", @grid.CellPlacement::new(row=1, column=2)),
    ("N3", @grid.CellPlacement::new(row=2, column=1)),
    ("N4", @grid.CellPlacement::new(row=2, column=2)),
  ])
  let scene = @grid_layout.Scene::new(
    spec,
    [
      @grid_layout.Item::new("N1", 90.0, 40.0),
      @grid_layout.Item::new("N2", 90.0, 40.0),
      @grid_layout.Item::new("N3", 90.0, 40.0),
      @grid_layout.Item::new("N4", 90.0, 40.0),
    ],
    edges=[
      @grid_layout.Edge::new("e1", "N1", "N4"),
      @grid_layout.Edge::new("e2", "N2", "N3"),
    ],
  )
  let res = @grid_layout.layout(scene)
  assert_eq(res.diagnostics.length(), 0)
  let geom = res.geometry.unwrap()
  assert_eq(@grid_layout.check(geom).length(), 0)
}
