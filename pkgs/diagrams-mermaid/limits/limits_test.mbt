///|
test "each limit type has the default values of the type that it replaced" {
  let swimlane = @limits.SwimlaneLimits::new()
  assert_eq(
    (
      swimlane.source,
      swimlane.output,
      swimlane.nodes,
      swimlane.edges,
      swimlane.depth,
      swimlane.work,
      swimlane.diagnostics,
      swimlane.metadata_depth,
      swimlane.metadata_work,
    ),
    (16777216, 16777216, 10000, 50000, 256, 1000000, 256, 256, 1000000),
  )
  assert_eq(@limits.max_metadata_depth, 256)
  let state = @limits.StateLimits::new()
  assert_eq(
    (
      state.source,
      state.output,
      state.states,
      state.regions,
      state.transitions,
      state.depth,
      state.diagnostics,
      state.work,
    ),
    (16777216, 16777216, 10000, 10000, 50000, 256, 256, 1000000),
  )
  let zenuml = @limits.ZenumlLimits::new()
  assert_eq(
    (
      zenuml.source,
      zenuml.output,
      zenuml.participants,
      zenuml.events,
      zenuml.depth,
      zenuml.diagnostics,
      zenuml.work,
    ),
    (16777216, 16777216, 10000, 50000, 256, 256, 1000000),
  )
  let architecture = @limits.ArchitectureLimits::new()
  assert_eq(
    (
      architecture.source,
      architecture.output,
      architecture.nodes,
      architecture.edges,
      architecture.alignments,
      architecture.depth,
      architecture.diagnostics,
      architecture.work,
    ),
    (16777216, 16777216, 10000, 50000, 10000, 256, 256, 1000000),
  )
}

///|
test "a caller sets one limit by name and compares limit values" {
  let limits = @limits.StateLimits::new(states=2)
  assert_eq(limits.states, 2)
  assert_eq(limits.transitions, 50000)
  assert_true(limits != @limits.StateLimits::new())
  assert_eq(
    @limits.ZenumlLimits::new(events=3),
    @limits.ZenumlLimits::new(events=3),
  )
}
