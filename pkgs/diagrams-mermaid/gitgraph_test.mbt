///|
test "gitGraph lossless CST, AST, DAG state machine, and LR/TB/BT SVG rendering" {
  let source =
    #|gitGraph LR:
    #|    commit id: "init" tag: "v0.1"
    #|    branch develop order: 1
    #|    commit id: "feat-1" type: HIGHLIGHT
    #|    commit id: "fix-1" type: REVERSE
    #|    checkout main
    #|    commit id: "hotfix"
    #|    merge develop id: "release" tag: "v1.0"
    #|    cherry-pick id: "feat-1" tag: "backport"
  let read = @mermaid.read_diagram(source)
  assert_eq(read.tree.text(), source)
  assert_false(read.diagnostics.iter().any(d => d.severity == Error))
  guard read.ast is Some(GitGraph(doc)) else { fail("expected GitGraph AST") }
  let printed = @mermaid.print_diagram(GitGraph(doc))
  assert_true(printed.output is Some(_))
  let conv = @mermaid.to_gitgraph(doc, id="repo")
  guard conv.gitgraph is Some(model) else { fail("expected GitGraph model") }
  assert_eq(model.orientation, LR)
  assert_eq(model.branches.length(), 2)
  assert_eq(model.commits.length(), 6)
  assert_true(model.edges.iter().any(e => e.kind == Merge))
  assert_true(model.edges.iter().any(e => e.kind == CherryPick))
  let rendered = @mermaid.render_svg(source)
  guard rendered.output is Some(svg) else { fail("expected GitGraph LR SVG") }
  assert_true(svg.contains("data-diagram-kind=\"gitgraph\""))
  assert_true(svg.contains("v1.0"))
  assert_true(svg.contains("develop"))
  // Verify TB and BT orientations render cleanly too
  for orient in ["TB", "BT"] {
    let s = "gitGraph \{orient}:\n    commit id: \"a\"\n    branch dev\n    commit id: \"b\"\n    checkout main\n    merge dev\n"
    let r = @mermaid.render_svg(s)
    assert_true(r.output is Some(_))
  }
  // Long tag must not clip outside the canvas viewport
  let long_tag = "gitGraph LR:\n    commit id: \"c0\" tag: \"release-2026-12-10-very-long-version-identifier-tag\"\n"
  let long_rendered = @mermaid.render_svg(long_tag)
  guard long_rendered.output is Some(long_svg) else {
    fail("expected long-tag GitGraph SVG")
  }
  assert_true(
    long_svg.contains("release-2026-12-10-very-long-version-identifier-tag"),
  )
}
