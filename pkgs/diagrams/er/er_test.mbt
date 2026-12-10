///|
test "validates clean ER diagram and catches dangling relationship" {
  let customer = @er.Entity::new("CUSTOMER", attributes=[
    @er.Attribute::new("uuid", "id", keys=[@er.KeyKind::PK]),
    @er.Attribute::new("string", "email", keys=[@er.KeyKind::UK]),
  ])
  let order = @er.Entity::new("ORDER", attributes=[
    @er.Attribute::new("uuid", "id", keys=[@er.KeyKind::PK]),
    @er.Attribute::new("uuid", "customer_id", keys=[@er.KeyKind::FK]),
  ])
  let rel = @er.Relationship::new(
    "r0",
    "CUSTOMER",
    "ORDER",
    left_cardinality=@er.Cardinality::ExactlyOne,
    right_cardinality=@er.Cardinality::ZeroOrMore,
    identifying=true,
    label="places",
  )
  let valid = @er.ErDiagram::new("shop", [customer, order], [rel])
  assert_eq(@er.validate(valid).length(), 0)
  let bad = @er.ErDiagram::new("shop", [customer], [rel])
  let diags = @er.validate(bad)
  assert_true(diags.iter().any(d => d.code == "er/missing-entity"))
}
