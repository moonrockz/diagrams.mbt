///|
test "agentflow model copies collections and validates cycles and endpoints" {
  let steps = [
    @agentflow.Step::new("in1", label="Prompt", kind=Input, flow="triage"),
    @agentflow.Step::new(
      "t1",
      label="Classify",
      kind=Decision,
      flow="triage",
      instruction="Pick bug or question",
    ),
  ]
  let model = @agentflow.AgentFlow::new(
    "af",
    steps[:],
    [
      @agentflow.Edge::new("e1", "in1", "t1"),
      @agentflow.Edge::new("e2", "t1", "gh", kind=ConnectorBinding),
    ],
    flows=[@agentflow.Flow::new("triage", label="Issue Triage", model="claude")],
    connectors=[
      @agentflow.Connector::new(
        "gh",
        label="GitHub",
        protocol="mcp",
        url="https://api.example/mcp",
      ),
    ],
    grid=@grid.GridSpec::new(columns=2),
  )
  steps[0] = @agentflow.Step::new("mutated")
  assert_eq(model.steps[0].id, "in1")
  assert_eq(@agentflow.validate(model).length(), 0)

  let cyclic = @agentflow.AgentFlow::new(
    "bad",
    [],
    [@agentflow.Edge::new("e1", "missing", "f1")],
    flows=[
      @agentflow.Flow::new("f1", parent="f2"),
      @agentflow.Flow::new("f2", parent="f1"),
    ],
  )
  let codes = @agentflow.validate(cyclic).map(d => d.code)
  assert_true(codes.contains("agentflow/ownership-cycle"))
  assert_true(codes.contains("agentflow/missing-endpoint"))
}
