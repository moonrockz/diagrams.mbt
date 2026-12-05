///|
test "empty projection preserves fixed and adaptive SVG" {
  let source = @flowchart.Flowchart::new(
    "projection",
    [@flowchart.Node::new("a")],
    [],
  )
  let view = @projection.flowchart(source).unwrap()
  for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
    assert_eq(
      @svg.render_flowchart_view(view, mode~),
      @svg.render_flowchart(source, mode~),
    )
  }
}

///|
test "status appearance follows theme and removal restores current baseline" {
  let source = @flowchart.Flowchart::new(
    "projection",
    [@flowchart.Node::new("a")],
    [],
  )
  let failed = @projection.flowchart(source, overrides=[
    { index: 0, status: Some(Failed), label: None, shape: None, },
  ]).unwrap()
  let theme = @theme.Theme::classic()
  let custom = @theme.Theme::{
    dark: { ..theme.dark, bg: @theme.Color::hex(0x182030), },
    light: { ..theme.light, bg: @theme.Color::hex(0xffffff), },
  }
  for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
    let changed = @svg.render_flowchart_view(failed, theme=custom, mode~)
    assert_true(changed.output is Some(_))
    assert_true(
      changed.output !=
      @svg.render_flowchart(source, theme=custom, mode~).output,
    )
    let reset = @projection.flowchart(source).unwrap()
    assert_true(
      @svg.render_flowchart_view(reset, theme=custom, mode~).output !=
      @svg.render_flowchart_view(reset, theme~, mode~).output,
    )
    assert_eq(
      @svg.render_flowchart_view(reset, theme=custom, mode~),
      @svg.render_flowchart(source, theme=custom, mode~),
    )
  }
  let adaptive = @svg.render_flowchart_view(failed, id_prefix="failed-").output.unwrap()
  assert_true(adaptive.contains("diagram {--projection-0-fill:"))
  assert_false(adaptive.contains("svg {--projection-0-fill:"))
  assert_true(adaptive.contains("prefers-color-scheme: light"))
  assert_false(
    @svg.render_flowchart_view(failed, mode=Fixed(Light)).output
    .unwrap()
    .contains("var("),
  )
}

///|
test "custom label and shape reach layout and composed contrast is checked" {
  let source = @flowchart.Flowchart::new(
    "projection",
    [@flowchart.Node::new("a")],
    [],
  )
  let view = @projection.flowchart(source, overrides=[
    {
      index: 0,
      status: Some(Failed),
      label: Some("a much larger custom label"),
      shape: Some("diamond"),
    },
  ]).unwrap()
  let geometry = @flowchart_layout.layout(view.model).geometry.unwrap()
  let original = @flowchart_layout.layout(source).geometry.unwrap()
  assert_true(geometry.width > original.width)
  let theme = @theme.Theme::classic()
  let scheme = @svg.StatusScheme::from_theme(theme)
  let black = @theme.Color::hex(0)
  let bad = @theme.FamilyColors::{ fill: black, stroke: black, ink: black, }
  let rendered = @svg.render_flowchart_view(view, status_scheme={
    ..scheme,
    failed: { dark: bad, light: bad, },
  })
  assert_true(
    rendered.diagnostics.iter().any(d => d.code == "projection/contrast"),
  )
  assert_true(rendered.output.unwrap().contains("data-shape=\"diamond\""))
}
