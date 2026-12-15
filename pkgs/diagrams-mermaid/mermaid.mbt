///|
/// The result of reading a Mermaid source: the lossless syntax tree, the
/// typed AST when the source has the `sequenceDiagram` header, and all
/// diagnostics.
pub struct ReadResult {
  tree : @cst.Node
  ast : @ast.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// Read a Mermaid sequence diagram. The text of `tree` is always equal to
/// `source`.
pub fn read(source : String) -> ReadResult {
  let parsed = @syntax.parse(source)
  {
    tree: parsed.tree,
    ast: @ast.lower(parsed.tree),
    diagnostics: parsed.diagnostics,
  }
}

///|
/// Canonical Mermaid text of `diagram`.
pub fn print(diagram : @ast.Diagram) -> String {
  @printer.print(diagram)
}

///|
/// The sequence model of `diagram`, with the conversion diagnostics.
pub fn to_sequence(diagram : @ast.Diagram) -> SequenceConversion {
  let converted = @sequence.to_sequence(diagram)
  { sequence: converted.sequence, diagnostics: converted.diagnostics, }
}

///|
/// The shared model of a Mermaid source, with reading and conversion
/// diagnostics. `diagram` is absent when reading or conversion has an error.
pub struct DiagramResult {
  diagram : @render.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// Read `source` and convert it to the shared model of its family.
pub fn to_diagram(source : String) -> DiagramResult {
  let r = read_diagram(source)
  if r.ast == None &&
    r.diagnostics.iter().any(d => d.code == "mermaid/unsupported-diagram") {
    let legacy = read(source)
    if !legacy.diagnostics.is_empty() &&
      legacy.diagnostics.iter().all(d => d.code != "mermaid/unknown-statement") {
      return { diagram: None, diagnostics: legacy.diagnostics, }
    }
  }
  let diagnostics = r.diagnostics.iter().to_array()
  if diagnostics.iter().any(d => d.severity == @diagrams.Severity::Error) {
    return {
      diagram: None,
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  guard r.ast is Some(ast) else {
    return {
      diagram: None,
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  let model = match ast {
    State(ast) => {
      let converted = to_state(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.state.map(model => @render.Diagram::State(model))
    }
    Flowchart(ast) => {
      let converted = to_flowchart(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.flowchart.map(model => @render.Diagram::Flowchart(model))
    }
    Zenuml(ast) => {
      let converted = to_zenuml_sequence(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.sequence.map(model => @render.Diagram::Sequence(model))
    }
    Architecture(ast) => {
      let converted = to_architecture(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.architecture.map(model => @render.Diagram::Architecture(model))
    }
    AgentFlow(ast) => {
      let converted = to_agentflow(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.agentflow.map(model => @render.Diagram::AgentFlow(model))
    }
    Er(ast) => {
      let converted = to_er(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.er.map(model => @render.Diagram::Er(model))
    }
    Journey(ast) => {
      let converted = to_journey(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.journey.map(model => @render.Diagram::Journey(model))
    }
    Requirement(ast) => {
      let converted = to_requirement(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.requirement.map(model => @render.Diagram::Requirement(model))
    }
    GitGraph(ast) => {
      let converted = to_gitgraph(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.gitgraph.map(model => @render.Diagram::GitGraph(model))
    }
    C4(ast) => {
      let converted = to_c4(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.c4.map(model => @render.Diagram::C4(model))
    }
    Sequence(ast) => {
      let converted = to_sequence(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      Some(@render.Diagram::Sequence(converted.sequence))
    }
    Swimlane(ast) => {
      let converted = to_swimlane(ast)
      for d in converted.diagnostics {
        diagnostics.push(d)
      }
      converted.swimlane.map(model => @render.Diagram::Swimlane(model))
    }
  }
  guard model is Some(model) else {
    return {
      diagram: None,
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  if diagnostics.iter().any(d => d.severity == @diagrams.Severity::Error) {
    return {
      diagram: None,
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  { diagram: Some(model), diagnostics: ReadOnlyArray::from_array(diagnostics), }
}

///|
/// Read `source` and render it with archify's classic theme as adaptive SVG.
/// The result has the diagnostics of reading, converting and rendering. A
/// source without a diagram gives no output.
pub fn render_svg(
  source : String,
  renderer~ : @svg.SvgRenderer = @svg.SvgRenderer::new(),
) -> @render.Rendered {
  let converted = to_diagram(source)
  let diagnostics = converted.diagnostics.iter().to_array()
  guard converted.diagram is Some(model) else {
    return @render.Rendered::failed("image/svg+xml", diagnostics[:])
  }
  let rendered = @render.Renderer::render(renderer, model)
  for d in rendered.diagnostics {
    diagnostics.push(d)
  }
  match rendered.output {
    Some(output) =>
      @render.Rendered::ok(output, "image/svg+xml", diagnostics=diagnostics[:])
    None => @render.Rendered::failed("image/svg+xml", diagnostics[:])
  }
}

///|
/// Every diagnostic code that reading can give.
pub let diagnostic_codes : ReadOnlyArray[String] = @syntax.diagnostic_codes

///|
/// Every diagnostic code that conversion can give. Reading uses
/// `diagnostic_codes`; link resolution uses `sequence/unresolved-link`.
pub let conversion_diagnostic_codes : ReadOnlyArray[String] = @sequence.diagnostic_codes
