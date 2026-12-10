///|
test "long commit tag stays within non-negative GitGraph canvas bounds" {
  let b = @model.Branch::new("main")
  let c = @model.Commit::new(
    "c0",
    "main",
    tag="release-2026-12-10-very-long-version-identifier-tag",
  )
  let view = @model.GitGraph::new("long", [b], [c], [])
  let geom = layout(view).geometry.unwrap()
  let node = geom.commits[0]
  let tb = node.tag_box.unwrap()
  assert_true(tb.x >= 0.0)
  assert_true(tb.y >= 0.0)
  assert_true(tb.x + tb.width <= geom.width.to_double())
  assert_true(tb.y + tb.height <= geom.height.to_double())
}
