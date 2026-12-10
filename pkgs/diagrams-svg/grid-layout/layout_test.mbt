///|
test "grid layout resolves pinned, partial and unconstrained items deterministically" {
  let spec = @grid.GridSpec::new(placements=[
    ("A", @grid.CellPlacement::new(row=1, column=2)),
    ("B", @grid.CellPlacement::new(row=2, column=1)),
    ("C", @grid.CellPlacement::new(row=1)),
  ])
  let scene = @grid_layout.Scene::new(spec, [
    @grid_layout.Item::new("A", 100.0, 40.0),
    @grid_layout.Item::new("B", 100.0, 40.0),
    @grid_layout.Item::new("C", 100.0, 40.0),
    @grid_layout.Item::new("D", 100.0, 40.0),
    @grid_layout.Item::new("E", 100.0, 40.0),
  ])
  let res = @grid_layout.layout(scene)
  assert_eq(res.diagnostics.length(), 0)
  let geom = res.geometry.unwrap()
  let a = geom.item("A").unwrap()
  let b = geom.item("B").unwrap()
  let c = geom.item("C").unwrap()
  let d = geom.item("D").unwrap()
  assert_eq((a.row, a.column), (1, 2))
  assert_eq((b.row, b.column), (2, 1))
  assert_eq((c.row, c.column), (1, 1))
  assert_eq((d.row, d.column), (1, 3))
  assert_eq(@grid_layout.check(geom).length(), 0)
}

///|
test "grid layout stacks siblings in shared cell and sizes nested sub-grid" {
  let spec = @grid.GridSpec::new(placements=[
    ("S1", @grid.CellPlacement::new(row=1, column=1)),
    ("S2", @grid.CellPlacement::new(row=1, column=1)),
    ("Box", @grid.CellPlacement::new(row=1, column=2)),
  ])
  let sub_spec = @grid.GridSpec::new(placements=[
    ("C1", @grid.CellPlacement::new(row=1, column=1)),
    ("C2", @grid.CellPlacement::new(row=1, column=2)),
  ])
  let scene = @grid_layout.Scene::new(spec, [
    @grid_layout.Item::new("S1", 90.0, 36.0),
    @grid_layout.Item::new("S2", 90.0, 36.0),
    @grid_layout.Item::new(
      "Box",
      100.0,
      60.0,
      heading_height=28.0,
      padding=16.0,
      children=[
        @grid_layout.Item::new("C1", 80.0, 36.0),
        @grid_layout.Item::new("C2", 80.0, 36.0),
      ],
      child_spec=sub_spec,
    ),
  ])
  let res = @grid_layout.layout(scene)
  assert_eq(res.diagnostics.length(), 0)
  let geom = res.geometry.unwrap()
  let s1 = geom.item("S1").unwrap()
  let s2 = geom.item("S2").unwrap()
  assert_eq(s1.stack_index, 0)
  assert_eq(s2.stack_index, 1)
  assert_true(s2.box.y > s1.box.y + s1.box.height)
  assert_eq(@grid_layout.check(geom).length(), 0)
}

///|
test "grid layout routes orthogonally around occupied intermediate cell" {
  let spec = @grid.GridSpec::new(placements=[
    ("A", @grid.CellPlacement::new(row=1, column=1)),
    ("Mid", @grid.CellPlacement::new(row=1, column=2)),
    ("B", @grid.CellPlacement::new(row=1, column=3)),
  ])
  let scene = @grid_layout.Scene::new(
    spec,
    [
      @grid_layout.Item::new("A", 90.0, 40.0),
      @grid_layout.Item::new("Mid", 90.0, 40.0),
      @grid_layout.Item::new("B", 90.0, 40.0),
    ],
    edges=[@grid_layout.Edge::new("e1", "A", "B")],
  )
  let res = @grid_layout.layout(scene)
  assert_eq(res.diagnostics.length(), 0)
  let geom = res.geometry.unwrap()
  assert_eq(geom.edges.length(), 1)
  assert_true(geom.edges[0].points.length() >= 4)
  assert_eq(@grid_layout.check(geom).length(), 0)
}
