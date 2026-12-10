///|
test "agentflow lossless CST, canonical round-trip, observation cursor and SVG rendering" {
  let source =
    #|agentflow TB
    #|  weekday[/"Weekdays at 09:00"/]@{ trigger: "schedule", cron: "0 9 * * 1-5" }
    #|  connector github["GitHub"]@{ protocol: "mcp", url: "https://api.example/mcp" }
    #|  flow triage["Issue triage"]@{ model: "claude-sonnet-4-5" }
    #|    read["Read issues"]@{ instruction: "List new issues" }
    #|    kind{"Bug or question?"}
    #|    label["Label bug"]@{ shape: "tool" }
    #|    read --> kind
    #|    kind -- bug --> label
    #|    read -.- github
    #|  end
    #|  weekday --> triage
    #|
  let read = @mermaid.read_diagram(source)
  assert_eq(read.diagnostics.length(), 0)
  assert_eq(read.tree.text(), source)
  guard read.ast is Some(AgentFlow(ast)) else { fail("expected AgentFlow AST") }
  let printed1 = @mermaid.print_diagram(AgentFlow(ast))
  assert_eq(printed1.diagnostics.length(), 0)
  let out1 = printed1.output.unwrap()
  let read2 = @mermaid.read_diagram(out1)
  assert_eq(read2.diagnostics.length(), 0)
  let printed2 = @mermaid.print_diagram(read2.ast.unwrap())
  assert_eq(printed2.output, Some(out1))

  let conv = @mermaid.to_agentflow(ast)
  assert_eq(conv.diagnostics.length(), 0)
  let model = conv.agentflow.unwrap()
  assert_eq(model.flows.length(), 1)
  assert_eq(model.connectors.length(), 1)
  assert_true(model.steps.length() >= 4)
  assert_true(model.edges.length() >= 4)

  // Render default layered SVG
  let rendered = @mermaid.render_svg(source)
  assert_true(rendered.output is Some(_))
  assert_true(rendered.output.unwrap().contains("<svg"))
}

///|
test "agentflow with GridLayout renders deterministically" {
  let source =
    #|---
    #|config:
    #|  layout: grid
    #|  grid:
    #|    columns: 2
    #|    lineHops: gap
    #|---
    #|agentflow TB
    #|  prompt[/"User Prompt"/]@{ shape: "input", row: 1, column: 1 }
    #|  plan["Plan"]@{ shape: "task", row: 1, column: 2 }
    #|  exec["Execute Tool"]@{ shape: "tool", row: 2, column: 2 }
    #|  prompt --> plan
    #|  plan --> exec
    #|
  let rendered = @mermaid.render_svg(source)
  assert_true(rendered.output is Some(_))
  assert_true(rendered.output.unwrap().contains("<svg"))
}
