///|
test "validates C4 diagram hierarchy and rejects ownership cycles" {
  let b1 = @c4.Boundary::new("b1", label="Core", kind=@c4.BoundaryKind::System)
  let p = @c4.Element::new(
    "user",
    label="Customer",
    kind=@c4.ElementKind::Person,
  )
  let s = @c4.Element::new(
    "api",
    label="API Gateway",
    kind=@c4.ElementKind::Container,
    technology="Go",
    parent="b1",
  )
  let r = @c4.Relationship::new(
    "r0",
    "user",
    "api",
    label="Uses",
    technology="HTTPS",
  )
  let valid = @c4.C4Diagram::new("ctx", @c4.C4Kind::Container, [p, s], [r], boundaries=[
    b1,
  ])
  assert_eq(@c4.validate(valid).length(), 0)
  let cyc_a = @c4.Boundary::new("a", parent="b")
  let cyc_b = @c4.Boundary::new("b", parent="a")
  let bad = @c4.C4Diagram::new("cyc", @c4.C4Kind::Context, [], [], boundaries=[
    cyc_a, cyc_b,
  ])
  assert_true(@c4.validate(bad).iter().any(d => d.code == "c4/ownership-cycle"))
}
