///|
/// Build an animation catalog for a GitGraph diagram.
pub fn Catalog::gitgraph(
  view : @gitgraph.GitGraph,
  limits~ : Limits = Limits::new(),
) -> CatalogResult {
  let build = builder(GitGraph(view), view.id, limits)
  if build.budget.failed {
    return build.finish()
  }
  let findings = @gitgraph.validate(
    view,
    commits_limit=limits.nodes,
    edges_limit=limits.edges,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    build.budget.diagnostics.append(findings)
    build.budget.failed = true
    return build.finish()
  }
  for c in view.commits {
    build.node({
      id: c.id,
      label: c.tag.unwrap_or(c.id),
      kind: GitGraphCommit,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for i, e in view.edges {
    if !build.budget.charge(
        e.id.length() + e.source.length() + e.target.length() + 1,
      ) {
      return build.finish()
    }
    let key = "gitgraph:\{view.id.length()}:\{view.id}:\{e.id.length()}:\{e.id}"
    build.flows[e.id] = build.occurrences.length()
    build.occurrence({
      key,
      index: i,
      kind: GitGraph(e),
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
      kind: GitGraphEdge,
      source: e.source,
      target: e.target,
      occurrence: Some(key),
      reversed: false,
    })
  }
  build.finish()
}
