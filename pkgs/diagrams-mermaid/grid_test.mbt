///|
test "mermaid flowchart grid front matter and inline override round-trip and render" {
  let source =
    #|---
    #|config:
    #|  layout: grid
    #|  grid:
    #|    columns: 2
    #|    curve: rounded
    #|    lineHops: gap
    #|    placements:
    #|      - id: A
    #|        row: 2
    #|        column: 1
    #|---
    #|flowchart TB
    #|  A@{ row: 1, column: 1 } --> B@{ row: 1, column: 2 }
    #|  B --> C@{ row: 2, column: 2 }
    #|
  let read = @mermaid.read_diagram(source)
  assert_eq(read.diagnostics.length(), 0)
  guard read.ast is Some(Flowchart(ast)) else { fail("expected Flowchart AST") }
  let conv = @mermaid.to_flowchart(ast)
  assert_eq(conv.diagnostics.length(), 0)
  let model = conv.flowchart.unwrap()
  assert_true(model.grid is Some(_))
  let a = model.nodes.iter().find_first(n => n.id == "A").unwrap()
  // Inline row: 1 overrides front matter row: 2
  assert_eq(a.placement.unwrap().row, Some(1))
  assert_eq(a.placement.unwrap().column, Some(1))
  let rendered = @mermaid.render_svg(source)
  assert_true(rendered.output is Some(_))
  assert_true(rendered.output.unwrap().contains("<svg"))
}

///|
test "mermaid state diagram grid front matter converts and renders" {
  let source =
    #|---
    #|config:
    #|  layout: grid
    #|  grid:
    #|    placements:
    #|      Idle: { row: 1, column: 1 }
    #|      Busy: { row: 1, column: 2 }
    #|---
    #|stateDiagram-v2
    #|  Idle --> Busy : start
    #|
  let read = @mermaid.read_diagram(source)
  assert_eq(read.diagnostics.length(), 0)
  guard read.ast is Some(State(ast)) else { fail("expected State AST") }
  let conv = @mermaid.to_state(ast)
  assert_eq(conv.diagnostics.length(), 0)
  let model = conv.state.unwrap()
  assert_true(model.grid is Some(_))
  let busy = model.states.iter().find_first(s => s.id == "Busy").unwrap()
  assert_eq(busy.placement.unwrap().column, Some(2))
  let rendered = @mermaid.render_svg(source)
  assert_true(rendered.output is Some(_))
  assert_true(rendered.output.unwrap().contains("<svg"))
}
