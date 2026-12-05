///|
test "projection composes overrides from the immutable baseline" {
  let source = @flowchart.Flowchart::new(
    "diagram",
    [@flowchart.Node::new("a")],
    [],
  )
  let view = @projection.flowchart(source, overrides=[
    {
      index: 0,
      label: Some("custom label"),
      shape: None,
      status: Some(Failed),
    },
    { index: 0, label: None, shape: Some("diamond"), status: None, },
  ]).unwrap()
  assert_eq(view.model.nodes[0].label, "custom label")
  assert_eq(view.model.nodes[0].shape, "diamond")
  assert_eq(view.nodes[0].status, Some(Failed))
  assert_eq(source.nodes[0].label, "a")
  let reset = @projection.flowchart(source).unwrap()
  assert_eq(reset.model, source)
  assert_eq(reset.nodes[0].key, view.nodes[0].key)
  assert_eq(reset.nodes[0].status, None)
  assert_true(
    view.tree.resolve(view.nodes[0].origin) is Some(Flowchart(Node(_))),
  )
}
