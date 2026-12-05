///|
fn source() -> @flowchart.Flowchart {
  @flowchart.Flowchart::new(
    "projection",
    [
      @flowchart.Node::new("a", groups=["g"]),
      @flowchart.Node::new("db", label="Store", shape="cylinder"),
    ],
    [@flowchart.Connection::new("e", "a", "db")],
    groups=[@flowchart.Group::new("g", label="Group")],
  )
}

///|
fn model() -> @projection.Model {
  @projection.Model::new(Flowchart(source())).unwrap()
}

///|
fn target(model : @projection.Model, id : String) -> @observation.Handle {
  model.tree.handle(model.tree.find(id)[0]).unwrap()
}

///|
fn applied(
  model : @projection.Model,
  overrides : Array[@projection.Override],
) -> @projection.View {
  @projection.apply_overrides(model, overrides).unwrap()
}

///|
test "an empty projection renders the existing bytes in every mode" {
  let model = model()
  let view = applied(model, [])
  for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
    let renderer = @svg.SvgRenderer::new(mode~)
    assert_eq(
      renderer.render_view(view),
      @svg.render_flowchart(source(), mode~),
    )
  }
  let renderer = @svg.SvgRenderer::new(id_prefix="x-")
  assert_eq(renderer.render_view(view), renderer.render(Flowchart(source())))
}

///|
test "status follows the theme and removal restores the current baseline" {
  let model = model()
  let failed = applied(model, [
    @projection.Override::new(target(model, "a"), status=Failed),
  ])
  let reset = applied(model, [])
  let theme = @theme.Theme::classic()
  let custom = @theme.Theme::{
    dark: { ..theme.dark, bg: @theme.Color::hex(0x182030), },
    light: { ..theme.light, bg: @theme.Color::hex(0xffffff), },
  }
  for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
    let renderer = @svg.SvgRenderer::new(theme=custom, mode~)
    let changed = renderer.render_view(failed)
    assert_true(changed.output is Some(_))
    assert_true(changed.output != renderer.render(Flowchart(source())).output)
    // The theme changed before recovery: recovery uses the new baseline.
    assert_eq(renderer.render_view(reset), renderer.render(Flowchart(source())))
    assert_true(
      renderer.render_view(reset).output !=
      @svg.SvgRenderer::new(theme~, mode~).render_view(reset).output,
    )
  }
  let adaptive = @svg.SvgRenderer::new(id_prefix="failed-").render_view(failed).output.unwrap()
  assert_true(adaptive.contains("diagram {--projection-0:"))
  assert_false(adaptive.contains("svg {--projection-0:"))
  assert_true(adaptive.contains("prefers-color-scheme: light"))
  assert_false(
    @svg.SvgRenderer::new(mode=Fixed(Light)).render_view(failed).output
    .unwrap()
    .contains("var("),
  )
}

///|
test "failure fill and selection outline coexist and keep the label baseline" {
  let model = model()
  let a = target(model, "a")
  let view = applied(model, [
    @projection.Override::new(a, fill=Status(Failed)),
    @projection.Override::new(a, decorations=[
      ("selection", Outline(Status(Selected))),
      ("failure", Badge("!", Status(Failed))),
    ]),
  ])
  let renderer = @svg.SvgRenderer::new(mode=Fixed(Dark))
  let scene = @svg.resolve(
    view,
    context=@svg.RenderContext::new(mode=Fixed(Dark)),
  )
  let body = scene.visual("2/body").unwrap()
  let scheme = @svg.StatusScheme::from_theme(@theme.Theme::classic())
  assert_eq(body.composed.dark.fill, scheme.failed.dark.fill)
  // Unspecified stroke and ink keep the node's baseline family.
  assert_eq(body.composed.dark.stroke, body.baseline.dark.stroke)
  assert_eq(body.composed.dark.ink, body.baseline.dark.ink)
  assert_eq(body.colors.stroke, None)
  let svg = renderer.render_view(view).output.unwrap()
  assert_true(svg.contains("data-projection-key=\"2/decoration/selection\""))
  assert_true(svg.contains("data-projection-key=\"2/decoration/failure\""))
  assert_true(svg.contains(scheme.failed.dark.fill.to_css()))
}

///|
test "a database node keeps its family; a failure override keeps that family" {
  let model = model()
  let db = target(model, "db")
  let plain = @svg.resolve(applied(model, []))
  let body = plain.visual("3/body").unwrap()
  assert_eq(body.family, Some(Database))
  assert_true(body.colors.is_empty())
  let failed = @svg.resolve(
    applied(model, [@projection.Override::new(db, status=Failed)]),
  )
  let body = failed.visual("3/body").unwrap()
  assert_eq(body.family, Some(Database))
  let scheme = @svg.StatusScheme::from_theme(@theme.Theme::classic())
  assert_eq(body.composed.light.fill, scheme.failed.light.fill)
  assert_eq(body.composed.dark.fill, scheme.failed.dark.fill)
}

///|
test "render policies see the context and baseline and win last" {
  let model = model()
  let view = applied(model, [
    @projection.Override::new(target(model, "a"), status=Warning),
  ])
  let seen = []
  let policy = @svg.RenderPolicy::new((context, visual) => {
    if visual.visual.appearance.status == Some(Warning) {
      seen.push((context.mode, visual.baseline.dark.fill))
      Some({
        ..@svg.Colors::none(),
        stroke: Some({
          dark: @theme.Color::hex(0xff00ff),
          light: @theme.Color::hex(0x800080),
        }),
      })
    } else {
      None
    }
  })
  let scene = @svg.resolve(view, policies=[policy])
  assert_eq(seen.length(), 1)
  let body = scene.visual("2/body").unwrap()
  assert_eq(body.composed.dark.stroke, @theme.Color::hex(0xff00ff))
  assert_eq(body.composed.light.stroke, @theme.Color::hex(0x800080))
}

///|
test "literal colors with low contrast are reported for that visual" {
  let model = model()
  let view = applied(model, [
    @projection.Override::new(
      target(model, "a"),
      fill=Literal("#000000"),
      ink=Literal("#111111"),
    ),
  ])
  let rendered = @svg.SvgRenderer::new().render_view(view)
  assert_true(
    rendered.diagnostics
    .iter()
    .any(d => d.code == "projection/contrast" && d.message.contains("2/body")),
  )
  let invalid = @svg.resolve(
    applied(model, [
      @projection.Override::new(target(model, "a"), fill=Literal("not a color")),
    ]),
  )
  assert_true(
    invalid.findings.iter().any(d => d.code == "projection/invalid-color"),
  )
}

///|
test "adaptive status colors use both variants without new decisions" {
  let model = model()
  let view = applied(model, [
    @projection.Override::new(target(model, "a"), status=Failed),
  ])
  let svg = @svg.SvgRenderer::new().render_view(view).output.unwrap()
  let scheme = @svg.StatusScheme::from_theme(@theme.Theme::classic())
  assert_true(
    svg.contains("--projection-0:\{scheme.failed.dark.fill.to_css()}"),
  )
  assert_true(
    svg.contains("--projection-0:\{scheme.failed.light.fill.to_css()}"),
  )
  assert_true(svg.contains("[data-theme=\"light\"]"))
}

///|
test "larger labels, new shapes and collapsed groups reach layout" {
  let model = model()
  let view = applied(model, [
    @projection.Override::new(
      target(model, "a"),
      label="a much larger custom label for layout",
      shape="diamond",
    ),
  ])
  guard view.layout is Flowchart(layout) else { fail("flowchart") }
  let geometry = @flowchart_layout.layout(layout).geometry.unwrap()
  let original = @flowchart_layout.layout(source()).geometry.unwrap()
  assert_true(geometry.width > original.width)
  let svg = @svg.SvgRenderer::new().render_view(view).output.unwrap()
  assert_true(svg.contains("data-shape=\"diamond\""))
  assert_true(svg.contains("a much larger custom label"))
  let collapsed = applied(model, [
    @projection.Override::new(target(model, "g"), collapsed=true),
  ])
  let folded = @svg.SvgRenderer::new().render_view(collapsed)
  assert_true(folded.output is Some(_))
  assert_true(
    folded.output != @svg.SvgRenderer::new().render(Flowchart(source())).output,
  )
  assert_true(folded.output.unwrap().contains("data-expanded=\"false\""))
}

///|
test "a themed session repaints a theme change without projection policies" {
  let model = model()
  let calls = Ref(0)
  let policy : @projection.Policy[Bool, Unit] = @projection.Policy::new(context => {
    calls.val += 1
    if context.state {
      [@projection.Override::new(target(context.model, "a"), status=Failed)]
    } else {
      []
    }
  })
  let projection = @projection.Session::new(model, true, (), policies=[policy]).unwrap()
  let session = @svg.ThemedSession::new(projection)
  assert_eq(calls.val, 1)
  let theme = @theme.Theme::classic()
  let custom = @theme.Theme::{
    dark: { ..theme.dark, bg: @theme.Color::hex(0x101010), },
    light: theme.light,
  }
  let repainted = session
    .update(renderer=@svg.SvgRenderer::new(theme=custom))
    .unwrap()
  assert_eq(calls.val, 1)
  assert_true(
    repainted.output !=
    @svg.SvgRenderer::new().render_view(projection.view()).output,
  )
  // Recovery after the theme change uses the new theme's baseline.
  let recovered = session.update(state=false).unwrap()
  assert_eq(
    recovered,
    @svg.SvgRenderer::new(theme=custom).render(Flowchart(source())),
  )
}
