///|
test "parse front matter grid sequence and map placements" {
  let seq_front =
    #|---
    #|config:
    #|  layout: grid
    #|  grid:
    #|    columns: 3
    #|    columnGap: 48
    #|    rowGap: 32
    #|    curve: rounded
    #|    edgeCornerRadius: 10
    #|    lineHops: gap
    #|    placements:
    #|      - id: A
    #|        row: 1
    #|        column: 1
    #|      - id: B
    #|        row: 2
    #|        column: 2
    #|        horizontalAlign: end
    #|---
  let res = @metadata.parse_front_matter_grid(seq_front)
  assert_eq(res.diagnostics.length(), 0)
  assert_false(res.has_non_grid_config)
  let spec = res.spec.unwrap()
  assert_eq(spec.columns, Some(3))
  assert_eq(spec.column_gap, Some(48.0))
  assert_eq(spec.row_gap, Some(32.0))
  assert_eq(spec.curve, Some(Rounded))
  assert_eq(spec.edge_corner_radius, Some(10.0))
  assert_eq(spec.line_hops, Some(Gap))
  assert_eq(
    spec.placement("A"),
    Some(@grid.CellPlacement::new(row=1, column=1)),
  )
  assert_eq(
    spec.placement("B"),
    Some(@grid.CellPlacement::new(row=2, column=2, horizontal_align=End)),
  )

  let map_front =
    #|---
    #|config:
    #|  layout: grid
    #|  grid:
    #|    lineHops: false
    #|    placements:
    #|      Idle: { row: 1, column: 1 }
    #|      Active: { row: 1, column: 2 }
    #|---
  let res2 = @metadata.parse_front_matter_grid(map_front)
  assert_eq(res2.diagnostics.length(), 0)
  let spec2 = res2.spec.unwrap()
  assert_eq(spec2.line_hops, Some(Off))
  assert_eq(
    spec2.placement("Active"),
    Some(@grid.CellPlacement::new(row=1, column=2)),
  )
}
