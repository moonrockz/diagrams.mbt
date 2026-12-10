///|
test "grid spec copies mutable placement inputs" {
  let input = [("A", @grid.CellPlacement::new(row=1, column=2))]
  let spec = @grid.GridSpec::new(columns=3, placements=input[:])
  input[0] = ("B", @grid.CellPlacement::new(row=3, column=3))
  assert_eq(spec.placements.length(), 1)
  assert_eq(
    spec.placement("A"),
    Some(@grid.CellPlacement::new(row=1, column=2)),
  )
  assert_eq(spec.placement("B"), None)
}

///|
test "grid placement merge prefers override fields" {
  let base = @grid.CellPlacement::new(
    row=1,
    column=1,
    horizontal_align=Start,
    vertical_align=Center,
  )
  let inline_override = @grid.CellPlacement::new(column=2, vertical_align=End)
  let merged = base.merge(inline_override)
  assert_eq(merged.row, Some(1))
  assert_eq(merged.column, Some(2))
  assert_eq(merged.horizontal_align, Some(Start))
  assert_eq(merged.vertical_align, Some(End))
}

///|
test "grid validation rejects zero, negative, duplicate, unknown and over-limit coordinates" {
  let bad = @grid.GridSpec::new(
    columns=0,
    column_gap=-1.0,
    edge_corner_radius=0.0 / 0.0,
    placements=[
      ("A", @grid.CellPlacement::new(row=0, column=1)),
      ("A", @grid.CellPlacement::new(row=1, column=-2)),
      ("Missing", @grid.CellPlacement::new(row=2, column=2)),
      ("Huge", @grid.CellPlacement::new(row=5000, column=1)),
    ],
  )
  let findings = @grid.validate(bad, known_targets=["A", "Huge"])
  let codes = findings.map(f => f.code)
  assert_true(codes.contains("grid/invalid-columns"))
  assert_true(codes.contains("grid/invalid-gap"))
  assert_true(codes.contains("grid/invalid-corner-radius"))
  assert_true(codes.contains("grid/invalid-coordinate"))
  assert_true(codes.contains("grid/duplicate-placement"))
  assert_true(codes.contains("grid/unknown-target"))
  assert_true(codes.contains("grid/coordinate-limit"))
}

///|
test "grid enum token round trips" {
  assert_eq(@grid.HorizontalAlign::parse("start"), Some(Start))
  assert_eq(@grid.HorizontalAlign::parse("RIGHT"), Some(End))
  assert_eq(@grid.VerticalAlign::parse("top"), Some(Start))
  assert_eq(@grid.VerticalAlign::parse("bottom"), Some(End))
  assert_eq(@grid.GridCurve::parse("linear"), Some(Linear))
  assert_eq(@grid.GridCurve::parse("rounded"), Some(Rounded))
  assert_eq(@grid.LineHopMode::parse("arc"), Some(Arc))
  assert_eq(@grid.LineHopMode::parse("gap"), Some(Gap))
  assert_eq(@grid.LineHopMode::parse("false"), Some(Off))
}
