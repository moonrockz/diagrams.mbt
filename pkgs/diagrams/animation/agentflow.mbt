///|
/// Build an animation catalog for an AgentFlow diagram.
pub fn Catalog::agentflow(
  view : @agentflow.AgentFlow,
  limits~ : Limits = Limits::new(),
) -> CatalogResult {
  let build = builder(AgentFlow(view), view.id, limits)
  if build.budget.failed {
    return build.finish()
  }
  let findings = @agentflow.validate(
    view,
    nodes_limit=limits.nodes,
    edges_limit=limits.edges,
    depth_limit=limits.depth,
    work_limit=limits.work,
  )
  if !findings.is_empty() {
    build.budget.diagnostics.append(findings)
    build.budget.failed = true
    return build.finish()
  }
  for f in view.flows {
    build.node({
      id: f.id,
      label: f.label,
      kind: AgentFlowFlow,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for s in view.steps {
    build.node({
      id: s.id,
      label: s.label,
      kind: AgentFlowStep,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for c in view.connectors {
    build.node({
      id: c.id,
      label: c.label,
      kind: AgentFlowConnector,
      occurrence: None,
      source_node: None,
      swimlane_node: None,
    })
  }
  for i, edge in view.edges {
    if !build.budget.charge(
        edge.id.length() + edge.source.length() + edge.target.length() + 1,
      ) {
      return build.finish()
    }
    let key = "agentflow:\{view.id.length()}:\{view.id}:\{edge.id.length()}:\{edge.id}"
    build.flows[edge.id] = build.occurrences.length()
    build.occurrence({
      key,
      index: i,
      kind: AgentFlow(edge),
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
    let ek : EdgeKind = match edge.kind {
      ConnectorBinding => Undirected
      Sequence | Branch => AgentFlowEdge
    }
    build.edge({
      kind: ek,
      source: edge.source,
      target: edge.target,
      occurrence: Some(key),
      reversed: false,
    })
    if ek == Undirected {
      build.edge({
        kind: ek,
        source: edge.target,
        target: edge.source,
        occurrence: Some(key),
        reversed: true,
      })
    }
  }
  build.finish()
}
