///|
test "validates clean Requirement diagram and detects dangling endpoint" {
  let req = @requirement.Requirement::new(
    "test_req",
    kind=@requirement.RequirementKind::Functional,
    req_id="1.1",
    text="System shall validate input",
    risk=@requirement.RiskLevel::High,
    verify_method=@requirement.VerifyMethod::Test,
  )
  let elem = @requirement.Element::new(
    "validator_svc",
    element_type="service",
    doc_ref="docs/validator.md",
  )
  let rel = @requirement.Relationship::new(
    "rel0",
    "validator_svc",
    "test_req",
    kind=@requirement.RelationshipKind::Satisfies,
  )
  let valid = @requirement.RequirementDiagram::new("reqs", [req], [elem], [rel])
  assert_eq(@requirement.validate(valid).length(), 0)
  let bad = @requirement.RequirementDiagram::new("reqs", [req], [], [rel])
  let diags = @requirement.validate(bad)
  assert_true(diags.iter().any(d => d.code == "requirement/missing-endpoint"))
}
