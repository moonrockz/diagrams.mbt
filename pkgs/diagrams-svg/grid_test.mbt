///|
test "flowchart grid layout honors Auto, Ignore and Force policies" {
  let base_nodes = [
    @flowchart.Node::new(
      "A",
      label="Alpha",
      placement=@grid.CellPlacement::new(row=1, column=1),
    ),
    @flowchart.Node::new(
      "B",
      label="Beta",
      placement=@grid.CellPlacement::new(row=1, column=2),
    ),
    @flowchart.Node::new(
      "C",
      label="Gamma",
      placement=@grid.CellPlacement::new(row=2, column=2),
    ),
  ]
  let edges = [
    @flowchart.Connection::new("e1", "A", "B"),
    @flowchart.Connection::new("e2", "B", "C"),
  ]
  let spec = @grid.GridSpec::new(columns=2, curve=Rounded, line_hops=Gap)
  let plain = @flowchart.Flowchart::new("plain", base_nodes[:], edges[:])
  let with_grid = plain.with_grid(Some(spec))
  let svg_plain = @svg.render_flowchart(plain, mode=Fixed(Light))
  let svg_auto = @svg.render_flowchart(with_grid, mode=Fixed(Light))
  let svg_ignore = @svg.render_flowchart(
    with_grid,
    mode=Fixed(Light),
    grid_policy=Ignore,
  )
  let svg_force = @svg.render_flowchart(
    plain,
    mode=Fixed(Light),
    grid_policy=Force(spec),
  )
  assert_true(svg_plain.output is Some(_))
  assert_true(svg_auto.output is Some(_))
  assert_eq(svg_ignore.output, svg_plain.output)
  assert_eq(svg_force.output, svg_auto.output)
  assert_true(svg_auto.output != svg_plain.output)
}

///|
test "state grid layout honors Auto and Ignore policies" {
  let states = [
    @state.State::new("Idle", label="Idle"),
    @state.State::new("Running", label="Running"),
    @state.State::new("Done", label="Done"),
  ]
  let transitions = [
    @state.Transition::new("t1", "Idle", "Running", label="start"),
    @state.Transition::new("t2", "Running", "Done", label="finish"),
  ]
  let spec = @grid.GridSpec::new(placements=[
    ("Idle", @grid.CellPlacement::new(row=1, column=1)),
    ("Running", @grid.CellPlacement::new(row=1, column=2)),
    ("Done", @grid.CellPlacement::new(row=2, column=2)),
  ])
  let plain = @state.StateDiagram::new("plain", states[:], transitions[:])
  let with_grid = plain.with_grid(Some(spec))
  let svg_plain = @svg.render_state(plain, mode=Fixed(Dark))
  let svg_auto = @svg.render_state(with_grid, mode=Fixed(Dark))
  let svg_ignore = @svg.render_state(
    with_grid,
    mode=Fixed(Dark),
    grid_policy=Ignore,
  )
  assert_true(svg_auto.output is Some(_))
  assert_eq(svg_ignore.output, svg_plain.output)
  assert_true(svg_auto.output != svg_plain.output)
}
