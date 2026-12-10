///|
test "observation cursor and walk cover ER entities, attributes and relationships" {
  let e = @er.Entity::new("USER", attributes=[
    @er.Attribute::new("uuid", "id", keys=[@er.KeyKind::PK]),
  ])
  let r = @er.Relationship::new("r0", "USER", "USER", label="follows")
  let diag = @er.ErDiagram::new("social", [e], [r])
  let tree = @observation.Tree::of(@render.Diagram::Er(diag)).unwrap()
  let kinds : Array[String] = []
  let outcome = tree.walk(obs => {
    if obs.phase == Enter {
      kinds.push(obs.element.family() + ":" + obs.element.kind_name())
    }
    Continue
  })
  assert_eq(outcome, Completed)
  assert_eq(kinds, [
    "er:diagram", "er:entity", "er:attribute", "er:relationship",
  ])
}

///|
test "observation cursor and walk cover Requirement nodes, elements and relationships" {
  let req = @requirement.Requirement::new("r1")
  let elem = @requirement.Element::new("e1")
  let rel = @requirement.Relationship::new("rel0", "e1", "r1")
  let diag = @requirement.RequirementDiagram::new("reqs", [req], [elem], [rel])
  let tree = @observation.Tree::of(@render.Diagram::Requirement(diag)).unwrap()
  let kinds : Array[String] = []
  let outcome = tree.walk(obs => {
    if obs.phase == Enter {
      kinds.push(obs.element.family() + ":" + obs.element.kind_name())
    }
    Continue
  })
  assert_eq(outcome, Completed)
  assert_eq(kinds, [
    "requirement:diagram", "requirement:requirement", "requirement:element", "requirement:relationship",
  ])
}
