///|
test "the default options give the result of the library facade" {
  let source = "stateDiagram-v2\n  [*] --> Idle\n  Idle --> Running : begin\n"
  assert_eq(@facade.render_svg(source), @mermaid.render_svg(source))
}

///|
test "the options reach the renderer" {
  let source = "stateDiagram-v2\n  [*] --> Idle\n"
  let renderer = @svg.SvgRenderer::new(mode=Fixed(Dark), id_prefix="x")
  assert_eq(
    @facade.render_svg(source, mode=Fixed(Dark), id_prefix="x"),
    @mermaid.render_svg(source, renderer~),
  )
}
