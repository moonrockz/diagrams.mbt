///|
fn sequence_source() -> @sequence.Sequence {
  let group = @sequence.BoxGroup::new("front", "Front")
  @sequence.Sequence::new(
    [
      @sequence.Participant::new("a", group~),
      @sequence.Participant::new("b"),
      @sequence.Participant::new("c", group~),
    ],
    [
      Message(@sequence.Message::new("a", "b", "hello")),
      Message(@sequence.Message::new("b", "c", "pass")),
    ],
  )
}

///|
fn bpmn_source() -> @bpmn.Bpmn {
  @bpmn.Bpmn::new(
    "process",
    [
      @bpmn.Node::new("start", StartEvent, label="Start"),
      @bpmn.Node::new("task", Task, label="Review"),
      @bpmn.Node::new("end", EndEvent, label="Done"),
    ],
    [
      @bpmn.Flow::new("f1", "start", "task"),
      @bpmn.Flow::new("f2", "task", "end"),
    ],
  )
}

///|
fn architecture_source() -> @architecture.Architecture {
  @architecture.Architecture::new(
    "arch",
    [
      @architecture.Service::new("db", label="Store", parent="api"),
      @architecture.Service::new("web", label="Web"),
    ],
    [
      @architecture.Connection::new(
        "c",
        @architecture.Endpoint::new("web", Right),
        @architecture.Endpoint::new("db", Left),
        target_head=true,
      ),
    ],
    groups=[@architecture.Group::new("api", label="API")],
    junctions=[@architecture.Junction::new("j", parent="api")],
  )
}

///|
fn regex_source() -> @regex.Regex {
  @regex.Regex::new("re", "seq", [
    @regex.Node::new("a", Literal("a")),
    @regex.Node::new("b", Literal("b")),
    @regex.Node::new("seq", Sequence(["a", "b"])),
  ])
}

///|
fn ebnf_source() -> @ebnf.Grammar {
  @ebnf.Grammar::new(
    "g",
    [
      Rule(@ebnf.Rule::new("r1", "expr", body="choice")),
      Note("n1", "a note"),
      Rule(@ebnf.Rule::new("r2", "term", body="t2")),
    ],
    [
      @ebnf.Node::new("choice", Choice(["t", "ref"])),
      @ebnf.Node::new("t", Terminal("x", Double)),
      @ebnf.Node::new("ref", Reference("term", Some("r2"))),
      @ebnf.Node::new("t2", Terminal("y", Double)),
    ],
  )
}

///|
fn data_tree_source() -> @data_tree.DataTree {
  @data_tree.DataTree::new("d", "root", [
    @data_tree.Node::object("root", [
      @data_tree.Member::named("m1", "a", "v1"),
      @data_tree.Member::named("m2", "b", "list"),
    ]),
    @data_tree.Node::new("v1", Number("1")),
    @data_tree.Node::array("list", [@data_tree.Member::index("m3", 0, "v2")]),
    @data_tree.Node::new("v2", Text("x")),
  ])
}

///|
/// Each family with an element that takes appearance overrides and an
/// element that takes decorations.
fn family_cases() -> Array[(String, @render.Diagram, String, String)] {
  [
    ("sequence participant", Sequence(sequence_source()), "b", "a"),
    ("sequence box", Sequence(sequence_source()), "front", "front"),
    ("bpmn task", Bpmn(bpmn_source()), "task", "task"),
    ("bpmn event and flow", Bpmn(bpmn_source()), "start", "f1"),
    ("architecture service", Architecture(architecture_source()), "web", "web"),
    ("architecture group", Architecture(architecture_source()), "api", "api"),
    ("architecture junction", Architecture(architecture_source()), "j", "c"),
    ("regex term", Regex(regex_source()), "a", "b"),
    ("ebnf term", Ebnf(ebnf_source()), "t", "ref"),
    ("ebnf rule and note", Ebnf(ebnf_source()), "n1", "r1"),
    ("data-tree box", DataTree(data_tree_source()), "list", "root"),
    ("data-tree row", DataTree(data_tree_source()), "m1", "m2"),
  ]
}

///|
fn output(rendered : @render.Rendered) -> String raise {
  guard rendered.output is Some(svg) else {
    fail("no output: \{@debug.to_string(rendered.diagnostics)}")
  }
  svg
}

///|
test "family projections without overrides render the existing bytes" {
  for case in family_cases() {
    let (_, diagram, _, _) = case
    let model = @projection.Model::new(diagram).unwrap()
    let view = applied(model, [])
    for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
      let renderer = @svg.SvgRenderer::new(mode~)
      assert_true(renderer.render(diagram).output is Some(_))
      assert_eq(renderer.render_view(view), renderer.render(diagram))
      let prefixed = @svg.SvgRenderer::new(mode~, id_prefix="p-")
      assert_eq(prefixed.render_view(view), prefixed.render(diagram))
    }
  }
}

///|
test "a failed status repaints one element and removal restores the bytes" {
  let scheme = @svg.StatusScheme::from_theme(@theme.Theme::classic())
  for case in family_cases() {
    let (name, diagram, id, _) = case
    let model = @projection.Model::new(diagram).unwrap()
    let failed = applied(model, [
      @projection.Override::new(target(model, id), status=Failed),
    ])
    let reset = applied(model, [])
    for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
      for
        renderer in [
          @svg.SvgRenderer::new(mode~),
          @svg.SvgRenderer::new(mode~, id_prefix="p-"),
        ] {
        let default = output(renderer.render(diagram))
        let changed = output(renderer.render_view(failed))
        assert_true(changed != default, msg="\{name} \{@debug.to_string(mode)}")
        assert_eq(output(renderer.render_view(reset)), default)
      }
    }
    let dark = output(
      @svg.SvgRenderer::new(mode=Fixed(Dark)).render_view(failed),
    )
    assert_true(dark.contains(scheme.failed.dark.fill.to_css()), msg=name)
    assert_false(dark.contains("var(--projection"), msg=name)
    let light = output(
      @svg.SvgRenderer::new(mode=Fixed(Light)).render_view(failed),
    )
    assert_true(light.contains(scheme.failed.light.fill.to_css()), msg=name)
    for
      renderer in [
        @svg.SvgRenderer::new(),
        @svg.SvgRenderer::new(id_prefix="p-"),
      ] {
      let adaptive = output(renderer.render_view(failed))
      assert_true(
        adaptive.contains("--projection-0:\{scheme.failed.dark.fill.to_css()}"),
        msg=name,
      )
      assert_true(
        adaptive.contains("--projection-0:\{scheme.failed.light.fill.to_css()}"),
        msg=name,
      )
      assert_true(adaptive.contains("var(--projection-0)"), msg=name)
      // Override variables are scoped with the rest of the stylesheet.
      assert_false(adaptive.contains("svg {--projection-0:"), msg=name)
    }
  }
}

///|
test "outline and badge decorations carry their visual keys" {
  for case in family_cases() {
    let (name, diagram, _, decorated) = case
    let model = @projection.Model::new(diagram).unwrap()
    let view = applied(model, [
      @projection.Override::new(target(model, decorated), decorations=[
        ("selection", Outline(Status(Selected))),
        ("failure", Badge("!", Status(Failed))),
      ]),
    ])
    let keys = view.visuals
      .iter()
      .filter(v => v.decoration is Some(_))
      .map(v => v.key)
      .to_array()
    assert_eq(keys.length(), 2)
    for mode in [@svg.Mode::Adaptive, Fixed(Dark), Fixed(Light)] {
      let renderer = @svg.SvgRenderer::new(mode~)
      let svg = output(renderer.render_view(view))
      for key in keys {
        assert_true(
          svg.contains("data-projection-key=\"\{key}\""),
          msg="\{name} \{key}",
        )
      }
      assert_true(svg.contains("class=\"projection-outline\""), msg=name)
      assert_true(svg.contains("class=\"projection-badge\""), msg=name)
      assert_eq(
        output(renderer.render_view(applied(model, []))),
        output(renderer.render(diagram)),
      )
    }
  }
}

///|
test "an explicit ink reaches the element's label" {
  for case in family_cases() {
    let (name, diagram, id, _) = case
    // A junction has no label, and a container box labels only its rows.
    if name == "architecture junction" || name == "data-tree box" {
      continue
    }
    let model = @projection.Model::new(diagram).unwrap()
    let view = applied(model, [
      @projection.Override::new(target(model, id), ink=Literal("#123456")),
    ])
    let svg = output(@svg.SvgRenderer::new(mode=Fixed(Dark)).render_view(view))
    assert_true(svg.contains("#123456"), msg=name)
  }
}

///|
test "scene playback ignores a view without overrides" {
  let diagrams : Array[@render.Diagram] = [
    Sequence(sequence_source()),
    Bpmn(bpmn_source()),
    Architecture(architecture_source()),
    Regex(regex_source()),
    DataTree(data_tree_source()),
  ]
  for diagram in diagrams {
    let model = @projection.Model::new(diagram).unwrap()
    let view = applied(model, [])
    let renderer = @svg.SvgRenderer::new()
    let projected = renderer.scene(view.layout).scene.unwrap()
    let original = renderer.scene(model.diagram).scene.unwrap()
    assert_eq(projected.canonical_svg, original.canonical_svg)
    assert_eq(projected.display_svg, original.display_svg)
    assert_eq(
      projected.paths.iter().map(p => (p.id, p.path, p.mask)).to_array(),
      original.paths.iter().map(p => (p.id, p.path, p.mask)).to_array(),
    )
    assert_eq(
      projected.nodes.iter().map(n => (n.endpoint, n.kind)).to_array(),
      original.nodes.iter().map(n => (n.endpoint, n.kind)).to_array(),
    )
    assert_eq(projected.canonical_svg, renderer.render(diagram).output.unwrap())
  }
}

///|
test "sequence participant baselines follow the painter's model order" {
  // Participant c sits in a box with a, so containment order differs from
  // the model order that the painter cycles families in.
  let model = @projection.Model::new(Sequence(sequence_source())).unwrap()
  let scene = @svg.resolve(applied(model, []))
  let geometry = @layout.layout(sequence_source())
  let theme = @theme.Theme::classic()
  for part in geometry.participants {
    let handle = target(model, part.id)
    let visual = scene.visuals
      .iter()
      .find_first(v => v.visual.origin == handle && v.visual.role == Body)
      .unwrap()
    assert_eq(visual.family, Some(part.family))
    assert_eq(visual.baseline.dark.fill, theme.dark.family(part.family).fill)
  }
}
