///|
test "observation cursor and walk cover nested C4 boundaries, elements and relationships" {
  let b1 = @c4.Boundary::new(
    "b1",
    label="Enterprise",
    kind=@c4.BoundaryKind::Enterprise,
  )
  let b2 = @c4.Boundary::new(
    "b2",
    label="System",
    kind=@c4.BoundaryKind::System,
    parent="b1",
  )
  let e1 = @c4.Element::new(
    "api",
    label="API",
    kind=@c4.ElementKind::Container,
    parent="b2",
  )
  let e2 = @c4.Element::new(
    "db",
    label="DB",
    kind=@c4.ElementKind::ContainerDb,
    parent="b2",
  )
  let r0 = @c4.Relationship::new("r0", "api", "db", label="Reads")
  let diag = @c4.C4Diagram::new("c4", @c4.C4Kind::Container, [e1, e2], [r0], boundaries=[
    b1, b2,
  ])
  let tree = @observation.Tree::of(@render.Diagram::C4(diag)).unwrap()
  let kinds : Array[String] = []
  let outcome = tree.walk(obs => {
    if obs.phase == Enter {
      kinds.push(obs.element.family() + ":" + obs.element.kind_name())
    }
    Continue
  })
  assert_eq(outcome, Completed)
  assert_eq(kinds, [
    "c4:diagram", "c4:boundary", "c4:boundary", "c4:element", "c4:element", "c4:relationship",
  ])
}
