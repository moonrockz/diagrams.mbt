///|
/// Multi-kind entry points preserve the sequence-only API.
#derive(Eq, Debug)
pub(all) enum ParsedDiagram {
  State(@state_ast.Diagram)
  Flowchart(@flowchart_ast.Diagram)
  Sequence(@ast.Diagram)
  Swimlane(@swimlane_ast.Diagram)
  Zenuml(@zenuml_ast.Diagram)
  Architecture(@architecture_ast.Diagram)
  AgentFlow(@agentflow_ast.Diagram)
  Er(@er_ast.Document)
  Journey(@journey_ast.Document)
  Requirement(@requirement_ast.Document)
  GitGraph(@gitgraph_ast.Document)
  C4(@c4_ast.Document)
}

///|
#derive(Eq, Debug)
pub(all) enum DiagramTree {
  State(@state_cst.Node)
  Flowchart(@swimlane_cst.Node)
  Sequence(@cst.Node)
  Swimlane(@swimlane_cst.Node)
  Zenuml(@zenuml_cst.Node)
  Architecture(@architecture_cst.Node)
  AgentFlow(@agentflow_cst.Node)
  Er(@er_cst.Node)
  Journey(@journey_cst.Node)
  Requirement(@requirement_cst.Node)
  GitGraph(@gitgraph_cst.Node)
  C4(@c4_cst.Node)
  Unsupported(String)
}

///|
pub fn DiagramTree::text(self : DiagramTree) -> String {
  match self {
    State(tree) => tree.text()
    Flowchart(tree) => tree.text()
    Sequence(tree) => tree.text()
    Swimlane(tree) => tree.text()
    Zenuml(tree) => tree.text()
    Architecture(tree) => tree.text()
    AgentFlow(tree) => tree.text()
    Er(tree) => tree.text()
    Journey(tree) => tree.text()
    Requirement(tree) => tree.text()
    GitGraph(tree) => tree.text()
    C4(tree) => tree.text()
    Unsupported(source) => source
  }
}

///|
#derive(Eq, Debug)
pub struct DiagramReadResult {
  tree : DiagramTree
  ast : ParsedDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
#derive(Eq, Debug)
pub struct DiagramPrintResult {
  output : String?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub fn read_diagram(
  source : String,
  limits~ : @limits.SwimlaneLimits = @limits.SwimlaneLimits::new(),
  zenuml_limits~ : @limits.ZenumlLimits = @limits.ZenumlLimits::new(),
  architecture_limits~ : @limits.ArchitectureLimits = @limits.ArchitectureLimits::new(),
  state_limits~ : @limits.StateLimits = @limits.StateLimits::new(),
  agentflow_limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
  er_limits~ : @limits.ErLimits = @limits.ErLimits::new(),
  journey_limits~ : @limits.JourneyLimits = @limits.JourneyLimits::new(),
  requirement_limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
  gitgraph_limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
  c4_limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> DiagramReadResult {
  if source.length() >
    limits.source
    .max(zenuml_limits.source)
    .max(architecture_limits.source)
    .max(state_limits.source)
    .max(agentflow_limits.source)
    .max(er_limits.source)
    .max(journey_limits.source)
    .max(requirement_limits.source)
    .max(gitgraph_limits.source)
    .max(c4_limits.source) {
    return {
      tree: Unsupported(source),
      ast: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "swimlane/source-limit", "Source limit exceeded",
        ),
      ],
    }
  }
  let mut front = false
  let mut directive = false
  for line in source.split("\n") {
    let mut text = @swimlane_syntax.trim_space(line.to_owned())
    if !directive {
      if text == "---" {
        front = !front
        continue
      }
      if front || text.is_empty() {
        continue
      }
    }
    // A directive consumes only through its closing delimiter. Keep scanning
    // the suffix, which may contain another directive or the diagram header.
    let mut remainder = text[:]
    while directive || remainder.has_prefix("%%{") {
      directive = true
      guard remainder.find("}%%") is Some(close) else { break }
      directive = false
      remainder = remainder[close + 3:]
      let mut whitespace = 0
      while whitespace < remainder.length() &&
            @swimlane_syntax.is_space(remainder.at(whitespace).to_int()) {
        whitespace += 1
      }
      remainder = remainder[whitespace:]
    }
    if directive {
      continue
    }
    text = remainder.to_owned()
    if text.is_empty() {
      continue
    }
    if text.has_prefix("%%") {
      continue
    }
    if text == "journey" {
      return read_journey(source, journey_limits)
    }
    if ["stateDiagram-v2", "stateDiagram"]
      .iter()
      .any(header => {
        text == header ||
        text.has_prefix(header + " ") ||
        text.has_prefix(header + "\t")
      }) {
      let result = @state_syntax.read(source, limits=state_limits)
      return {
        tree: State(result.tree),
        ast: result.ast.map(ast => State(ast)),
        diagnostics: result.diagnostics,
      }
    }
    if text.has_prefix("zenuml") &&
      (
        text.length() == 6 ||
        @swimlane_syntax.is_space(text.at(6).to_int()) ||
        text.at(6).to_int() == 59
      ) {
      let result = @zenuml_syntax.read(source, limits=zenuml_limits)
      return {
        tree: Zenuml(result.tree),
        ast: result.ast.map(ast => Zenuml(ast)),
        diagnostics: result.diagnostics,
      }
    }
    if ["agentflow-beta", "agentflow"]
      .iter()
      .any(header => {
        text == header ||
        text.has_prefix(header + " ") ||
        text.has_prefix(header + "\t")
      }) {
      let result = @agentflow_syntax.read(source, limits=agentflow_limits)
      return {
        tree: AgentFlow(result.tree),
        ast: result.ast.map(ast => AgentFlow(ast)),
        diagnostics: result.diagnostics,
      }
    }
    if text == "erDiagram" ||
      text.has_prefix("erDiagram ") ||
      text.has_prefix("erDiagram\t") {
      let result = @er_syntax.parse_ast(source, limits=er_limits)
      return {
        tree: Er(result.cst),
        ast: result.document.map(doc => Er(doc)),
        diagnostics: result.diagnostics,
      }
    }
    if text == "requirementDiagram" ||
      text.has_prefix("requirementDiagram ") ||
      text.has_prefix("requirementDiagram\t") {
      let result = @requirement_syntax.parse_ast(
        source,
        limits=requirement_limits,
      )
      return {
        tree: Requirement(result.cst),
        ast: result.document.map(doc => Requirement(doc)),
        diagnostics: result.diagnostics,
      }
    }
    if text == "gitGraph" ||
      text.has_prefix("gitGraph ") ||
      text.has_prefix("gitGraph:") ||
      text.has_prefix("gitGraph\t") {
      let result = @gitgraph_syntax.parse_ast(source, limits=gitgraph_limits)
      return {
        tree: GitGraph(result.cst),
        ast: result.document.map(doc => GitGraph(doc)),
        diagnostics: result.diagnostics,
      }
    }
    if ["C4Context", "C4Container", "C4Component", "C4Dynamic", "C4Deployment"]
      .iter()
      .any(header => {
        text == header ||
        text.has_prefix(header + " ") ||
        text.has_prefix(header + "\t")
      }) {
      let result = @c4_syntax.parse_ast(source, limits=c4_limits)
      return {
        tree: C4(result.cst),
        ast: result.document.map(doc => C4(doc)),
        diagnostics: result.diagnostics,
      }
    }
    if text.has_prefix("architecture-beta") &&
      (
        text.length() == 17 ||
        @swimlane_syntax.is_space(text.at(17).to_int()) ||
        text.at(17).to_int() == 59
      ) {
      let result = @architecture_syntax.read(source, limits=architecture_limits)
      return {
        tree: Architecture(result.tree),
        ast: result.ast.map(ast => Architecture(ast)),
        diagnostics: result.diagnostics,
      }
    }
    for header in ["flowchart-elk", "flowchart", "graph"] {
      if text.has_prefix(header) &&
        (
          text.length() == header.length() ||
          @swimlane_syntax.is_space(text.at(header.length()).to_int()) ||
          text.at(header.length()).to_int() == 59
        ) {
        let result = @flowchart_syntax.read(source, header~, limits~)
        return {
          tree: Flowchart(result.tree),
          ast: result.ast.map(value => Flowchart(value)),
          diagnostics: result.diagnostics,
        }
      }
    }
    if text.has_prefix("swimlane-beta") &&
      (
        text.length() == 13 ||
        @swimlane_syntax.is_space(text.at(13).to_int()) ||
        text.at(13).to_int() == 59
      ) {
      if source.length() > limits.source {
        return {
          tree: Unsupported(source),
          ast: None,
          diagnostics: [
            @diagrams.Diagnostic::error(
              "swimlane/source-limit", "Source limit exceeded",
            ),
          ],
        }
      }
      let result = @swimlane_syntax.read(source, limits~)
      return {
        tree: Swimlane(result.tree),
        ast: result.ast.map(ast => Swimlane(ast)),
        diagnostics: result.diagnostics,
      }
    }
    if text.has_prefix("sequenceDiagram") {
      if source.length() > limits.source {
        return {
          tree: Unsupported(source),
          ast: None,
          diagnostics: [
            @diagrams.Diagnostic::error(
              "swimlane/source-limit", "Source limit exceeded",
            ),
          ],
        }
      }
      let result = read(source)
      return {
        tree: Sequence(result.tree),
        ast: result.ast.map(ast => Sequence(ast)),
        diagnostics: result.diagnostics,
      }
    }
    break
  }
  {
    tree: Unsupported(source),
    ast: None,
    diagnostics: [
      @diagrams.Diagnostic::error(
        "mermaid/unsupported-diagram", "Expected sequenceDiagram, swimlane-beta, flowchart, graph, zenuml, architecture-beta, stateDiagram or stateDiagram-v2",
      ),
    ],
  }
}

///|
pub fn print_diagram(
  diagram : ParsedDiagram,
  limits~ : @limits.SwimlaneLimits = @limits.SwimlaneLimits::new(),
  zenuml_limits~ : @limits.ZenumlLimits = @limits.ZenumlLimits::new(),
  architecture_limits~ : @limits.ArchitectureLimits = @limits.ArchitectureLimits::new(),
  state_limits~ : @limits.StateLimits = @limits.StateLimits::new(),
  agentflow_limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
  er_limits~ : @limits.ErLimits = @limits.ErLimits::new(),
  journey_limits~ : @limits.JourneyLimits = @limits.JourneyLimits::new(),
  requirement_limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
  gitgraph_limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
  c4_limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> DiagramPrintResult {
  match diagram {
    State(ast) => {
      let result = @state_printer.print(ast, limits=state_limits)
      { output: result.output, diagnostics: result.diagnostics, }
    }
    Flowchart(ast) => {
      let result = @flowchart_printer.print(ast, limits~)
      { output: result.output, diagnostics: result.diagnostics, }
    }
    Zenuml(ast) => {
      let result = @zenuml_printer.print(ast, limits=zenuml_limits)
      { output: result.output, diagnostics: result.diagnostics, }
    }
    Architecture(ast) => {
      let result = @architecture_printer.print(ast, limits=architecture_limits)
      { output: result.output, diagnostics: result.diagnostics, }
    }
    AgentFlow(ast) => {
      let result = @agentflow_printer.print(ast, limits=agentflow_limits)
      { output: result.output, diagnostics: result.diagnostics, }
    }
    Er(ast) =>
      match @er_printer.print(ast, limits=er_limits) {
        Ok(out) => { output: Some(out), diagnostics: [], }
        Err(diags) => { output: None, diagnostics: diags, }
      }
    Journey(ast) => print_journey(ast, journey_limits)
    Requirement(ast) =>
      match @requirement_printer.print(ast, limits=requirement_limits) {
        Ok(out) => { output: Some(out), diagnostics: [], }
        Err(diags) => { output: None, diagnostics: diags, }
      }
    GitGraph(ast) =>
      match @gitgraph_printer.print(ast, limits=gitgraph_limits) {
        Ok(out) => { output: Some(out), diagnostics: [], }
        Err(diags) => { output: None, diagnostics: diags, }
      }
    C4(ast) =>
      match @c4_printer.print(ast, limits=c4_limits) {
        Ok(out) => { output: Some(out), diagnostics: [], }
        Err(diags) => { output: None, diagnostics: diags, }
      }
    Sequence(ast) => {
      let output = print(ast)
      if output.length() > limits.output {
        {
          output: None,
          diagnostics: [
            @diagrams.Diagnostic::error(
              "mermaid/print-limit", "Output limit exceeded",
            ),
          ],
        }
      } else {
        { output: Some(output), diagnostics: [], }
      }
    }
    Swimlane(ast) => {
      let result = @swimlane_printer.print(ast, limits~)
      { output: result.output, diagnostics: result.diagnostics, }
    }
  }
}

///|
pub fn to_swimlane(
  diagram : @swimlane_ast.Diagram,
  limits~ : @limits.SwimlaneLimits = @limits.SwimlaneLimits::new(),
  id~ : String = "swimlane",
) -> SwimlaneConversion {
  let converted = @swimlane_conversion.to_swimlane(diagram, limits~, id~)
  { swimlane: converted.swimlane, diagnostics: converted.diagnostics, }
}

///|
pub extend ParsedDiagram with Eq::{equal, not_equal}

///|
pub extend ParsedDiagram with @debug.Debug::{to_repr}

///|
pub extend DiagramTree with Eq::{equal, not_equal}

///|
pub extend DiagramTree with @debug.Debug::{to_repr}

///|
pub extend DiagramReadResult with Eq::{equal, not_equal}

///|
pub extend DiagramReadResult with @debug.Debug::{to_repr}

///|
pub extend DiagramPrintResult with Eq::{equal, not_equal}

///|
pub extend DiagramPrintResult with @debug.Debug::{to_repr}

///|
/// Existing sequence-only inventories retain their original meaning.
pub let swimlane_diagnostic_codes : ReadOnlyArray[String] = @swimlane_syntax.diagnostic_codes

///|
pub let swimlane_conversion_diagnostic_codes : ReadOnlyArray[String] = @swimlane_conversion.diagnostic_codes

///|
/// The codes of the findings that `print_diagram` can report for a swimlane diagram.
pub let swimlane_print_diagnostic_codes : ReadOnlyArray[String] = @swimlane_printer.diagnostic_codes

///|
pub fn to_zenuml_sequence(
  diagram : @zenuml_ast.Diagram,
  limits~ : @limits.ZenumlLimits = @limits.ZenumlLimits::new(),
) -> ZenumlConversion {
  let converted = @zenuml_conversion.convert(diagram, limits~)
  { sequence: converted.sequence, diagnostics: converted.diagnostics, }
}

///|
pub fn to_architecture(
  diagram : @architecture_ast.Diagram,
  limits~ : @limits.ArchitectureLimits = @limits.ArchitectureLimits::new(),
  id~ : String = "architecture",
) -> ArchitectureConversion {
  let converted = @architecture_conversion.to_architecture(
    diagram,
    limits~,
    id~,
  )
  { architecture: converted.architecture, diagnostics: converted.diagnostics, }
}

///|
pub let zenuml_diagnostic_codes : ReadOnlyArray[String] = @zenuml_syntax.diagnostic_codes

///|
pub let zenuml_conversion_diagnostic_codes : ReadOnlyArray[String] = @zenuml_conversion.diagnostic_codes

///|
/// The codes of the findings that `print_diagram` can report for a ZenUML diagram.
pub let zenuml_print_diagnostic_codes : ReadOnlyArray[String] = @zenuml_printer.diagnostic_codes

///|
pub let architecture_diagnostic_codes : ReadOnlyArray[String] = @architecture_syntax.diagnostic_codes

///|
pub let architecture_conversion_diagnostic_codes : ReadOnlyArray[String] = @architecture_conversion.diagnostic_codes

///|
pub fn to_flowchart(
  diagram : @flowchart_ast.Diagram,
  limits~ : @limits.SwimlaneLimits = @limits.SwimlaneLimits::new(),
  id~ : String = "flowchart",
) -> FlowchartConversion {
  let converted = @flowchart_conversion.to_flowchart(diagram, limits~, id~)
  { flowchart: converted.flowchart, diagnostics: converted.diagnostics, }
}

///|
pub let flowchart_diagnostic_codes : ReadOnlyArray[String] = @flowchart_syntax.diagnostic_codes

///|
pub let flowchart_conversion_diagnostic_codes : ReadOnlyArray[String] = @flowchart_conversion.diagnostic_codes

///|
pub fn to_state(
  diagram : @state_ast.Diagram,
  limits~ : @limits.StateLimits = @limits.StateLimits::new(),
  id~ : String = "state",
) -> StateConversion {
  let converted = @state_conversion.to_state(diagram, limits~, id~)
  { state: converted.state, diagnostics: converted.diagnostics, }
}

///|
pub let state_diagnostic_codes : ReadOnlyArray[String] = @state_syntax.diagnostic_codes

///|
pub let state_conversion_diagnostic_codes : ReadOnlyArray[String] = @state_conversion.diagnostic_codes

///|
pub fn to_agentflow(
  diagram : @agentflow_ast.Diagram,
  limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
  id~ : String = "agentflow",
) -> AgentFlowConversion {
  let converted = @agentflow_conversion.to_agentflow(diagram, limits~, id~)
  { agentflow: converted.agentflow, diagnostics: converted.diagnostics, }
}

///|
pub let agentflow_diagnostic_codes : ReadOnlyArray[String] = @agentflow_syntax.diagnostic_codes

///|
pub let agentflow_conversion_diagnostic_codes : ReadOnlyArray[String] = @agentflow_conversion.diagnostic_codes

///|
pub fn to_er(
  diagram : @er_ast.Document,
  limits~ : @limits.ErLimits = @limits.ErLimits::new(),
  id~ : String = "er",
) -> ErConversion {
  let converted = @er_conversion.convert(diagram, limits~, id~)
  { er: converted.diagram, diagnostics: converted.diagnostics, }
}

///|
pub fn to_requirement(
  diagram : @requirement_ast.Document,
  limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
  id~ : String = "requirement",
) -> RequirementConversion {
  let converted = @requirement_conversion.convert(diagram, limits~, id~)
  { requirement: converted.diagram, diagnostics: converted.diagnostics, }
}

///|
pub fn to_gitgraph(
  diagram : @gitgraph_ast.Document,
  limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
  id~ : String = "gitgraph",
) -> GitGraphConversion {
  let converted = @gitgraph_conversion.convert(diagram, limits~, id~)
  { gitgraph: converted.diagram, diagnostics: converted.diagnostics, }
}

///|
pub fn to_c4(
  diagram : @c4_ast.Document,
  limits~ : @limits.C4Limits = @limits.C4Limits::new(),
  id~ : String = "c4",
) -> C4Conversion {
  let converted = @c4_conversion.convert(diagram, limits~, id~)
  { c4: converted.diagram, diagnostics: converted.diagnostics, }
}
