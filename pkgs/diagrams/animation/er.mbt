///|
/// Build an animation catalog for an ER diagram.
pub fn Catalog::er(
  view : @er.ErDiagram,
  limits~ : Limits = Limits::new(),
) -> CatalogResult {
  let build = builder(Er(view), view.id, limits)
  if build.budget.failed {
    return build.finish()
  }
  let findings = @er.validate(
    view,
    entities_limit=limits.nodes,
    relationships_limit=limits.edges,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    build.budget.diagnostics.append(findings)
    build.budget.failed = true
    return build.finish()
  }
  for e in view.entities {
    build.node({
      id: e.id,
      label: e.display_name(),
      kind: ErEntity,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for i, rel in view.relationships {
    if !build.budget.charge(
        rel.id.length() + rel.left.length() + rel.right.length() + 1,
      ) {
      return build.finish()
    }
    let key = "er:\{view.id.length()}:\{view.id}:\{rel.id.length()}:\{rel.id}"
    build.flows[rel.id] = build.occurrences.length()
    build.occurrence({
      key,
      index: i,
      kind: Er(rel),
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
      kind: ErRelationship,
      source: rel.left,
      target: rel.right,
      occurrence: Some(key),
      reversed: false,
    })
  }
  build.finish()
}
