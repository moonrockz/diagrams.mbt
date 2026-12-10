///|
/// Build an animation catalog for a C4 diagram.
pub fn Catalog::c4(
  view : @c4.C4Diagram,
  limits~ : Limits = Limits::new(),
) -> CatalogResult {
  let build = builder(C4(view), view.id, limits)
  if build.budget.failed {
    return build.finish()
  }
  let findings = @c4.validate(
    view,
    nodes_limit=limits.nodes,
    relationships_limit=limits.edges,
    depth_limit=limits.depth,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    build.budget.diagnostics.append(findings)
    build.budget.failed = true
    return build.finish()
  }
  for b in view.boundaries {
    build.node({
      id: b.id,
      label: b.label,
      kind: C4Boundary,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for e in view.elements {
    build.node({
      id: e.id,
      label: e.label,
      kind: C4Element,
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
    let key = "c4:\{view.id.length()}:\{view.id}:\{rel.id.length()}:\{rel.id}"
    build.flows[rel.id] = build.occurrences.length()
    build.occurrence({
      key,
      index: i,
      kind: C4(rel),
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
      kind: C4Relationship,
      source: rel.source,
      target: rel.target,
      occurrence: Some(key),
      reversed: rel.kind == RelBack,
    })
    if rel.kind == BiRel {
      build.edge({
        kind: C4Relationship,
        source: rel.target,
        target: rel.source,
        occurrence: Some(key),
        reversed: true,
      })
    }
  }
  build.finish()
}
