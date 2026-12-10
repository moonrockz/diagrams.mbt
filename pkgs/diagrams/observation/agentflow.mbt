///|
/// AgentFlow diagram elements. Edges are references and are not followed during containment walks.
#derive(Eq, Debug)
pub(all) enum AgentFlowElement {
  Diagram(String)
  Flow(@agentflow.Flow)
  Step(@agentflow.Step)
  Connector(@agentflow.Connector)
  Edge(@agentflow.Edge)
}

///|
pub extend AgentFlowElement with Eq::{equal, not_equal}

///|
pub extend AgentFlowElement with @debug.Debug::{to_repr}

///|
pub fn AgentFlowElement::kind_name(self : AgentFlowElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Flow(_) => "flow"
    Step(_) => "step"
    Connector(_) => "connector"
    Edge(_) => "edge"
  }
}

///|
pub fn AgentFlowElement::id(self : AgentFlowElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Flow(v) => Some(v.id)
    Step(v) => Some(v.id)
    Connector(v) => Some(v.id)
    Edge(v) => Some(v.id)
  }
}

///|
/// Index an AgentFlow diagram. Flows own child flows and steps; connectors and edges sit at root.
pub fn Tree::agentflow(
  view : @agentflow.AgentFlow,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(AgentFlow(Diagram(view.id)), limits)
  let flows = view.flows.map(f => {
    let idx = b.add(
      AgentFlow(Flow(f)),
      span=binding_span(f.origin),
      slot=b.slot("flow"),
    )
    b.register("flow", f.id, idx)
    idx
  })
  let steps = view.steps.map(s => {
    b.add(AgentFlow(Step(s)), span=binding_span(s.origin), slot=b.slot("step"))
  })
  for c in view.connectors {
    b.add(
      AgentFlow(Connector(c)),
      span=binding_span(c.origin),
      slot=b.slot("connector"),
    )
    |> ignore
  }
  for e in view.edges {
    b.add(AgentFlow(Edge(e)), span=binding_span(e.origin), slot=b.slot("edge"))
    |> ignore
  }
  for i, f in view.flows {
    if f.parent is Some(pid) {
      b.own(flows[i], b.container("flow", pid))
    }
  }
  for i, s in view.steps {
    if s.flow is Some(fid) {
      b.own(steps[i], b.container("flow", fid))
    }
  }
  b.finish(revision)
}
