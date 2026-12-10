///|
/// Build an animation catalog for a Requirement diagram.
pub fn Catalog::requirement(
  view : @requirement.RequirementDiagram,
  limits~ : Limits = Limits::new(),
) -> CatalogResult {
  let build = builder(Requirement(view), view.id, limits)
  if build.budget.failed {
    return build.finish()
  }
  let findings = @requirement.validate(
    view,
    nodes_limit=limits.nodes,
    relationships_limit=limits.edges,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    build.budget.diagnostics.append(findings)
    build.budget.failed = true
    return build.finish()
  }
  for r in view.requirements {
    build.node({
      id: r.id,
      label: r.name,
      kind: RequirementNode,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for e in view.elements {
    build.node({
      id: e.id,
      label: e.name,
      kind: RequirementElement,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for i, rel in view.relationships {
    if !build.budget.charge(
        rel.id.length() + rel.source.length() + rel.target.length() + 1,
      ) {
      return build.finish()
    }
    let key = "requirement:\{view.id.length()}:\{view.id}:\{rel.id.length()}:\{rel.id}"
    build.flows[rel.id] = build.occurrences.length()
    build.occurrence({
      key,
      index: i,
      kind: Requirement(rel),
      path: [],
      source: None,
      flow: None,
      message: None,
      swimlane_connection: None,
      railroad_connector: None,
      railroad_term: None,
      data_member: None,
      data_node: None,
    })
    build.edge({
      kind: RequirementRelationship,
      source: rel.source,
      target: rel.target,
      occurrence: Some(key),
      reversed: false,
    })
  }
  build.finish()
}
