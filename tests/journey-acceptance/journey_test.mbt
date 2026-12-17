///|
let example =
  #|journey
  #|    title From a GitHub issue to verified delivery
  #|    section Intake
  #|      Inspect the issue: 4: Maintainer
  #|      Track the issue: 5: Maintainer
  #|      Draft product intent: 3: Maintainer
  #|    section Delivery
  #|      Refine the intent: 3: Maintainer, Engineer
  #|      Create an OpenSpec change: 4: Engineer
  #|      Deliver the fix: 4: Engineer
  #|    section Verification
  #|      Check the result from the original work item: 5: Maintainer

///|
test "edit, reopen and draw the issue delivery journey" {
  let read = @mermaid.read_diagram(example)
  assert_eq(read.tree.text(), example)
  guard read.ast is Some(Journey(doc)) else { fail("expected a journey") }
  assert_eq(doc.sections.length(), 3)
  assert_eq(doc.sections[1].tasks[0].actors, ["Maintainer", "Engineer"])
  let edited = doc.with_score(0, 1, 4)
  guard @mermaid.print_diagram(Journey(edited)).output is Some(source) else {
    fail("print")
  }
  assert_eq(
    source.trim().to_owned(),
    example.replace(old="Track the issue: 5", new="Track the issue: 4"),
  )
  let again = @mermaid.read_diagram(source)
  assert_eq(again.ast, Some(Journey(edited)))
  assert_eq(@mermaid.print_diagram(Journey(edited)).output, Some(source))
  for mode in [@svg.Mode::Fixed(Light), Fixed(Dark)] {
    let renderer = @svg.SvgRenderer::new(mode~)
    let result = @mermaid.render_svg(source, renderer~)
    guard result.output is Some(svg) else { fail("render") }
    assert_eq(@mermaid.render_svg(source, renderer~).output, Some(svg))
    assert_true(svg.contains("Check the result from the original work item"))
    assert_true(svg.contains("Maintainer, Engineer"))
    assert_true(svg.contains("3/5"))
  }
}

///|
test "comments and CRLF survive while the edited score has canonical spelling" {
  let source = "%% path\r\n\r\njourney\r\n  Review: 1\r\n  section Later\r\n  Review: 5: A, B\r\n"
  let read = @mermaid.read_diagram(source)
  assert_eq(read.tree.text(), source)
  guard read.ast is Some(Journey(doc)) else { fail("journey") }
  assert_eq(doc.sections[0].name, None)
  assert_true(doc.sections[0].tasks[0].actors.is_empty())
  assert_eq(doc.sections[1].tasks[0].actors, ["A", "B"])
  assert_eq(
    @mermaid.print_diagram(Journey(doc)).output,
    Some("journey\n      Review: 1\n    section Later\n      Review: 5: A, B\n"),
  )
  let updated = doc.with_score(1, 0, 2)
  assert_eq(updated.sections[0].tasks[0].score, 1)
  assert_eq(doc.sections[1].tasks[0].score, 5)
  assert_eq(updated.sections[1].tasks[0].score, 2)
}

///|
test "a bad field keeps the original document and locates the repair" {
  for
    line in [
      "A: 0", "A: 6", "A: 2.5", "A: ", "A", " : 4", "A: 4:", "A: 4: B,", "A: 4: A,,B",
      "A: 3: A:B", "title again", "section",
    ] {
    let source = "journey\ntitle Example\n  " + line + "\nEnd: 4\n"
    let read = @mermaid.read_diagram(source)
    assert_eq(read.tree.text(), source)
    assert_true(read.ast is None, msg=line)
    assert_eq(read.diagnostics[0].span.unwrap().start.line, 3)
    assert_true(@mermaid.render_svg(source).output is None)
  }
  let error = @mermaid.read_diagram("journey\r\n  Track:  0: M\r\n").diagnostics[0]
  assert_eq(error.code, "journey/score")
  assert_eq(error.span.unwrap().start.column, 11)
  let extra = @mermaid.read_diagram("journey\nA: 3: A:B").diagnostics[0]
  assert_eq(extra.span.unwrap().start.column, 8)
  let missing = @mermaid.read_diagram("journey\nA: 3: A,,B").diagnostics[0]
  assert_eq(missing.span.unwrap().start.column, 9)
  assert_true(@mermaid.read_diagram("journey\n").ast is None)
}

///|
test "limits are inclusive and conversion also checks edited values" {
  guard @mermaid.read_diagram(example).ast is Some(Journey(doc)) else {
    fail("parse")
  }
  let size = example.length()
  let printed = @mermaid.print_diagram(Journey(doc)).output.unwrap()
  for delta in [-1, 0, 1] {
    let ok = delta >= 0
    for
      limit in [
        @limits.JourneyLimits::new(tasks=7 + delta),
        @limits.JourneyLimits::new(actors=8 + delta),
        @limits.JourneyLimits::new(sections=3 + delta),
      ] {
      let r = @mermaid.read_diagram(example, journey_limits=limit)
      assert_eq(r.ast is Some(_), ok)
      assert_eq(r.tree.text(), example)
      assert_eq(@mermaid.to_journey(doc, limits=limit).journey is Some(_), ok)
      assert_eq(
        @mermaid.print_diagram(Journey(doc), journey_limits=limit).output
        is Some(_),
        ok,
      )
    }
    let limits = @limits.JourneyLimits::new(
      source=size + delta,
      output=printed.length() + delta,
    )
    assert_eq(
      @mermaid.read_diagram(example, journey_limits=limits).ast is Some(_),
      ok,
    )
    assert_eq(
      @mermaid.print_diagram(Journey(doc), journey_limits=limits).output
      is Some(_),
      ok,
    )
  }
  let invalid = doc.with_score(0, 0, 6)
  assert_true(@mermaid.to_journey(invalid).journey is None)
  assert_true(@mermaid.print_diagram(Journey(invalid)).output is None)
}

///|
test "direct model and parsed model have the same escaped drawing and byte limit" {
  let task : @journey.Task = {
    label: "Review <draft> & send",
    score: 3,
    actors: ["Zoë"],
  }
  let model = @journey.Journey::new([{ name: None, tasks: [task], }])
  let source = "journey\nReview <draft> & send: 3: Zoë"
  assert_eq(@mermaid.to_diagram(source).diagram, Some(Journey(model)))
  let renderer = @svg.SvgRenderer::new()
  let svg = renderer.render(Journey(model)).output.unwrap()
  assert_eq(@mermaid.render_svg(source).output, Some(svg))
  assert_true(svg.contains("Review &lt;draft&gt; &amp; send"))
  assert_false(svg.contains("<draft>"))
  for delta in [-1, 0, 1] {
    let budget = @utf8.encode(svg).length() + delta
    let r = @svg.SvgRenderer::new(
      journey_limits=@layout.Limits::new(output_bytes=budget),
    ).render(Journey(model))
    if delta < 0 {
      assert_true(r.output is None)
      assert_eq(r.diagnostics[0].code, "journey/render-limit")
    } else {
      assert_eq(r.output, Some(svg))
    }
  }
  for bad in [{ ..task, score: 6, }, { ..task, label: " ", }] {
    let invalid = @journey.Journey::new([{ name: None, tasks: [bad], }])
    assert_true(renderer.render(Journey(invalid)).output is None)
  }
}

///|
test "the issue journey fits the same scale in both themes and supports inspection" {
  guard @mermaid.to_diagram(example).diagram is Some(Journey(model)) else {
    fail("parse")
  }
  let geometry = @layout.layout(model).unwrap()
  let last = geometry.bands[2].columns[0]
  assert_true(last.x + last.width <= geometry.width)
  let theme = @theme.Theme::classic()
  for palette in [theme.dark, theme.light] {
    assert_true(@layout.check(geometry, palette).is_empty())
  }
  for delta in [-1, 0, 1] {
    let limits = @layout.Limits::new(width=geometry.width + delta)
    assert_eq(@layout.layout(model, limits~) is Ok(_), delta >= 0)
  }
  let projected = @projection.Model::new(Journey(model)).unwrap()
  assert_eq(projected.tree.length(), 11)
  assert_eq(projected.tree.element(10).unwrap().id(), Some("task-2-0"))
  let session = @projection.Session::new(projected, (), ()).unwrap()
  let renderer = @svg.SvgRenderer::new()
  assert_eq(
    renderer.render_view(session.view()).output,
    renderer.render(Journey(model)).output,
  )
  assert_true(renderer.scene(Journey(model)).scene is None)
}

///|
test "printing never turns an edited task into a directive or silently trims it" {
  guard @mermaid.read_diagram("journey\nA: 4").ast is Some(Journey(doc)) else {
    fail("parse")
  }
  let task = doc.sections[0].tasks[0]
  for label in ["title\tExample", "section\tLater", " Review", "Check: status"] {
    let edited = {
      ..doc,
      sections: [{ name: None, tasks: [{ ..task, label, }], }],
    }
    assert_true(
      @mermaid.print_diagram(Journey(edited)).output is None,
      msg=label,
    )
  }
}
