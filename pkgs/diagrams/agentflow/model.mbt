///|
/// Immutable domain model for AI agent workflows (`agentflow` / `agentflow-beta`).
/// All execution metadata (`model`, `instruction`, `trigger`, `cron`, `protocol`, `url`)
/// remains inert data; the library never invokes models, tools or schedules.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "agentflow/duplicate-id", "agentflow/duplicate-edge-id", "agentflow/missing-owner",
  "agentflow/ownership-cycle", "agentflow/missing-endpoint", "agentflow/invalid-limits",
  "agentflow/model-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum StepKind {
  Input
  Task
  Tool
  Decision
  RefDoc
  Unsupported(String)
}

///|
pub extend StepKind with Eq::{equal, not_equal}

///|
pub extend StepKind with @debug.Debug::{to_repr}

///|
pub fn StepKind::parse(value : String) -> StepKind {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "input" | "trigger" => Input
    "task" | "prompt" | "step" | "rect" | "rounded" | "" => Task
    "tool" | "action" => Tool
    "decision" | "diamond" | "branch" => Decision
    "refdoc" | "doc" | "document" | "memory" | "context" => RefDoc
    other => Unsupported(other)
  }
}

///|
pub fn StepKind::token(self : StepKind) -> String {
  match self {
    Input => "input"
    Task => "task"
    Tool => "tool"
    Decision => "decision"
    RefDoc => "refdoc"
    Unsupported(name) => name
  }
}

///|
#derive(Eq, Debug)
pub(all) enum EdgeKind {
  Sequence
  Branch
  ConnectorBinding
}

///|
pub extend EdgeKind with Eq::{equal, not_equal}

///|
pub extend EdgeKind with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Flow {
  id : String
  label : String
  parent : String?
  model : String?
  instruction : String?
  metadata : ReadOnlyArray[(String, String)]
  expanded : Bool
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Flow with Eq::{equal, not_equal}

///|
pub extend Flow with @debug.Debug::{to_repr}

///|
pub fn Flow::new(
  id : String,
  label~ : String = id,
  parent? : String,
  model? : String,
  instruction? : String,
  metadata~ : ArrayView[(String, String)] = [],
  expanded~ : Bool = true,
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Flow {
  {
    id,
    label,
    parent,
    model,
    instruction,
    metadata: ReadOnlyArray::from_iter(metadata.iter()),
    expanded,
    placement,
    origin,
  }
}

///|
pub fn Flow::with_label(self : Flow, label : String) -> Flow {
  { ..self, label, }
}

///|
pub fn Flow::with_expanded(self : Flow, expanded : Bool) -> Flow {
  { ..self, expanded, }
}

///|
#derive(Eq, Debug)
pub struct Step {
  id : String
  label : String
  kind : StepKind
  flow : String?
  model : String?
  instruction : String?
  trigger : String?
  metadata : ReadOnlyArray[(String, String)]
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Step with Eq::{equal, not_equal}

///|
pub extend Step with @debug.Debug::{to_repr}

///|
pub fn Step::new(
  id : String,
  label~ : String = id,
  kind~ : StepKind = Task,
  flow? : String,
  model? : String,
  instruction? : String,
  trigger? : String,
  metadata~ : ArrayView[(String, String)] = [],
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Step {
  {
    id,
    label,
    kind,
    flow,
    model,
    instruction,
    trigger,
    metadata: ReadOnlyArray::from_iter(metadata.iter()),
    placement,
    origin,
  }
}

///|
pub fn Step::with_label(self : Step, label : String) -> Step {
  { ..self, label, }
}

///|
pub fn Step::with_kind(self : Step, kind : StepKind) -> Step {
  { ..self, kind, }
}

///|
#derive(Eq, Debug)
pub struct Connector {
  id : String
  label : String
  protocol : String?
  url : String?
  metadata : ReadOnlyArray[(String, String)]
  placement : @grid.CellPlacement?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Connector with Eq::{equal, not_equal}

///|
pub extend Connector with @debug.Debug::{to_repr}

///|
pub fn Connector::new(
  id : String,
  label~ : String = id,
  protocol? : String,
  url? : String,
  metadata~ : ArrayView[(String, String)] = [],
  placement? : @grid.CellPlacement,
  origin? : @flowchart.SourceBinding,
) -> Connector {
  {
    id,
    label,
    protocol,
    url,
    metadata: ReadOnlyArray::from_iter(metadata.iter()),
    placement,
    origin,
  }
}

///|
pub fn Connector::with_label(self : Connector, label : String) -> Connector {
  { ..self, label, }
}

///|
#derive(Eq, Debug)
pub struct Edge {
  id : String
  source : String
  target : String
  label : String
  kind : EdgeKind
  origin : @flowchart.SourceBinding?
}

///|
pub extend Edge with Eq::{equal, not_equal}

///|
pub extend Edge with @debug.Debug::{to_repr}

///|
pub fn Edge::new(
  id : String,
  source : String,
  target : String,
  label~ : String = "",
  kind~ : EdgeKind = Sequence,
  origin? : @flowchart.SourceBinding,
) -> Edge {
  { id, source, target, label, kind, origin, }
}

///|
pub fn Edge::with_label(self : Edge, label : String) -> Edge {
  { ..self, label, }
}

///|
#derive(Eq, Debug)
pub struct AgentFlow {
  id : String
  direction : @flowchart.Direction
  flows : ReadOnlyArray[Flow]
  steps : ReadOnlyArray[Step]
  connectors : ReadOnlyArray[Connector]
  edges : ReadOnlyArray[Edge]
  title : String?
  accessibility_title : String?
  accessibility_description : String?
  grid : @grid.GridSpec?
}

///|
pub extend AgentFlow with Eq::{equal, not_equal}

///|
pub extend AgentFlow with @debug.Debug::{to_repr}

///|
pub fn AgentFlow::new(
  id : String,
  steps : ArrayView[Step],
  edges : ArrayView[Edge],
  flows~ : ArrayView[Flow] = [],
  connectors~ : ArrayView[Connector] = [],
  direction~ : @flowchart.Direction = TB,
  title? : String,
  accessibility_title? : String,
  accessibility_description? : String,
  grid? : @grid.GridSpec,
) -> AgentFlow {
  {
    id,
    direction,
    flows: ReadOnlyArray::from_iter(flows.iter()),
    steps: ReadOnlyArray::from_iter(steps.iter()),
    connectors: ReadOnlyArray::from_iter(connectors.iter()),
    edges: ReadOnlyArray::from_iter(edges.iter()),
    title,
    accessibility_title,
    accessibility_description,
    grid,
  }
}

///|
pub fn AgentFlow::with_flows(
  self : AgentFlow,
  flows : ArrayView[Flow],
) -> AgentFlow {
  { ..self, flows: ReadOnlyArray::from_iter(flows.iter()), }
}

///|
pub fn AgentFlow::with_steps(
  self : AgentFlow,
  steps : ArrayView[Step],
) -> AgentFlow {
  { ..self, steps: ReadOnlyArray::from_iter(steps.iter()), }
}

///|
pub fn AgentFlow::with_connectors(
  self : AgentFlow,
  connectors : ArrayView[Connector],
) -> AgentFlow {
  { ..self, connectors: ReadOnlyArray::from_iter(connectors.iter()), }
}

///|
pub fn AgentFlow::with_edges(
  self : AgentFlow,
  edges : ArrayView[Edge],
) -> AgentFlow {
  { ..self, edges: ReadOnlyArray::from_iter(edges.iter()), }
}

///|
pub fn AgentFlow::with_grid(
  self : AgentFlow,
  grid : @grid.GridSpec?,
) -> AgentFlow {
  { ..self, grid, }
}

///|
/// Bounded structural validation for an AgentFlow model.
pub fn validate(
  model : AgentFlow,
  nodes_limit~ : Int32 = 10000,
  edges_limit~ : Int32 = 50000,
  depth_limit~ : Int32 = 256,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  if nodes_limit <= 0 || edges_limit <= 0 || depth_limit <= 0 || work_limit <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "agentflow/invalid-limits", "AgentFlow limits must be positive",
      ),
    ]
  }
  if model.flows.length() + model.steps.length() + model.connectors.length() >
    nodes_limit ||
    model.edges.length() > edges_limit {
    return [
      @diagrams.Diagnostic::error(
        "agentflow/model-limit", "AgentFlow element or edge limit exceeded",
      ),
    ]
  }
  fn push_err(code : String, msg : String) {
    if out.length() < 256 {
      out.push(@diagrams.Diagnostic::error("agentflow/" + code, msg))
    }
  }
  let ids : Map[String, Bool] = Map([])
  let flow_map : Map[String, Flow] = Map([])
  for f in model.flows {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if f.id.is_empty() || ids.contains(f.id) {
      push_err("duplicate-id", "Duplicate or empty flow ID: " + f.id)
    } else {
      ids[f.id] = true
      flow_map[f.id] = f
    }
  }
  for s in model.steps {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if s.id.is_empty() || ids.contains(s.id) {
      push_err("duplicate-id", "Duplicate or empty step ID: " + s.id)
    } else {
      ids[s.id] = true
    }
  }
  for c in model.connectors {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if c.id.is_empty() || ids.contains(c.id) {
      push_err("duplicate-id", "Duplicate or empty connector ID: " + c.id)
    } else {
      ids[c.id] = true
    }
  }
  // Flow ownership cycles and missing parents
  for f in model.flows {
    let mut cur = f.parent
    let seen : Map[String, Bool] = Map([(f.id, true)])
    let mut depth = 0
    while cur is Some(pid) {
      work += 1
      depth += 1
      if work > work_limit || depth > depth_limit {
        push_err("model-limit", "Flow ownership check budget exhausted")
        return ReadOnlyArray::from_array(out)
      }
      if seen.contains(pid) {
        push_err("ownership-cycle", "Flow ownership cycle involving " + f.id)
        break
      }
      seen[pid] = true
      match flow_map.get(pid) {
        Some(parent) => cur = parent.parent
        None => {
          push_err("missing-owner", "Missing parent flow " + pid)
          break
        }
      }
    }
  }
  for s in model.steps {
    if s.flow is Some(fid) && !flow_map.contains(fid) {
      push_err(
        "missing-owner",
        "Step '\{s.id}' references missing flow '\{fid}'",
      )
    }
  }
  let edge_ids : Map[String, Bool] = Map([])
  for e in model.edges {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if e.id.is_empty() || edge_ids.contains(e.id) {
      push_err("duplicate-edge-id", "Duplicate or empty edge ID: " + e.id)
    } else {
      edge_ids[e.id] = true
    }
    if !ids.contains(e.source) {
      push_err("missing-endpoint", "Missing edge source: " + e.source)
    }
    if !ids.contains(e.target) {
      push_err("missing-endpoint", "Missing edge target: " + e.target)
    }
  }
  if model.grid is Some(spec) {
    let targets = ids.keys().to_array()
    let gl = @grid.Limits::new(
      cells=nodes_limit,
      depth=depth_limit,
      work=work_limit,
    )
    for d in @grid.validate(spec, known_targets=targets[:], limits=gl) {
      if out.length() < 256 {
        out.push(d)
      }
    }
  }
  for f in model.flows {
    if f.placement is Some(p) {
      for d in @grid.validate_placement(f.id, p) {
        if out.length() < 256 {
          out.push(d)
        }
      }
    }
  }
  for s in model.steps {
    if s.placement is Some(p) {
      for d in @grid.validate_placement(s.id, p) {
        if out.length() < 256 {
          out.push(d)
        }
      }
    }
  }
  for c in model.connectors {
    if c.placement is Some(p) {
      for d in @grid.validate_placement(c.id, p) {
        if out.length() < 256 {
          out.push(d)
        }
      }
    }
  }
  ReadOnlyArray::from_array(out)
}
