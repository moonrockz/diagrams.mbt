///|
/// The result of `to_sequence`: the sequence model and the conversion findings.
pub struct SequenceConversion {
  sequence : @sequence_model.Sequence
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// The result of `to_zenuml_sequence`. `sequence` is `None` when a finding
/// prevents a complete model.
#derive(Eq, Debug)
pub struct ZenumlConversion {
  sequence : @sequence_model.Sequence?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend ZenumlConversion with Eq::{equal, not_equal}

///|
pub extend ZenumlConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_swimlane`. `swimlane` is `None` when a finding prevents a
/// complete model.
#derive(Eq, Debug)
pub struct SwimlaneConversion {
  swimlane : @swimlane_model.Swimlane?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend SwimlaneConversion with Eq::{equal, not_equal}

///|
pub extend SwimlaneConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_flowchart`. `flowchart` is `None` when a finding prevents
/// a complete model.
#derive(Eq, Debug)
pub struct FlowchartConversion {
  flowchart : @flowchart_model.Flowchart?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend FlowchartConversion with Eq::{equal, not_equal}

///|
pub extend FlowchartConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_architecture`. `architecture` is `None` when a finding
/// prevents a complete model.
pub struct ArchitectureConversion {
  architecture : @architecture_model.Architecture?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// The result of `to_state`. `state` is `None` when a finding prevents a
/// complete model.
pub struct StateConversion {
  state : @state_model.StateDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// The result of `to_agentflow`. `agentflow` is `None` when a finding prevents a complete model.
#derive(Eq, Debug)
pub struct AgentFlowConversion {
  agentflow : @agentflow_model.AgentFlow?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend AgentFlowConversion with Eq::{equal, not_equal}

///|
pub extend AgentFlowConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_er`.
#derive(Eq, Debug)
pub struct ErConversion {
  er : @er_model.ErDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend ErConversion with Eq::{equal, not_equal}

///|
pub extend ErConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_requirement`.
#derive(Eq, Debug)
pub struct RequirementConversion {
  requirement : @requirement_model.RequirementDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend RequirementConversion with Eq::{equal, not_equal}

///|
pub extend RequirementConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_gitgraph`.
#derive(Eq, Debug)
pub struct GitGraphConversion {
  gitgraph : @gitgraph_model.GitGraph?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend GitGraphConversion with Eq::{equal, not_equal}

///|
pub extend GitGraphConversion with @debug.Debug::{to_repr}

///|
/// The result of `to_c4`.
#derive(Eq, Debug)
pub struct C4Conversion {
  c4 : @c4_model.C4Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend C4Conversion with Eq::{equal, not_equal}

///|
pub extend C4Conversion with @debug.Debug::{to_repr}
