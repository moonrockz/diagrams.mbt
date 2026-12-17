///|
/// Writes the expected result of each operation of the npm package for each fixture.
///
/// Usage: `oracle <output-dir> <fixtures-dir>...`. For each fixture `<dir>/<name>.mmd` it
/// writes `<output-dir>/<dir>-<name>.json`, where `/` in the directory is `_`, with the
/// source and the result of each operation in the JSON form of design DATA-1:
///
/// - `read`: `read_diagram` of the source.
/// - `print`: `print_diagram` of the typed tree of `read`, or `null` without a tree.
/// - `convert`: `null` without a tree, else the name of the converter of the family of
///   the tree (`toState`, `toFlowchart`, `toSequence`, `toSwimlane`, `toZenumlSequence`
///   or `toArchitecture`) and its result.
/// - `sequence`: for a sequence tree, `read` of the source and `print` of its tree.
/// - `render`: `render_svg` of the source. `renderDark` has the mode `Fixed(Dark)`, and
///   `renderLight` the mode `Fixed(Light)` and the ID prefix `doc-`.
///
/// The oracle calls the MoonBit library directly and does not use the operations of the
/// codec that take and return text, so the Node.js tests compare the package with it.
async fn main {
  let args = @env.args()
  guard args.length() >= 3 else {
    eprintln("Usage: oracle <output-dir> <fixtures-dir>...")
    @env.exit(2)
  }
  let output = args[1]
  try {
    let mut count = 0
    for dir in args[2:] {
      let group = dir.replace_all(old="/", new="_")
      let names = @fs.readdir(dir).filter(name => name.has_suffix(".mmd"))
      names.sort()
      for name in names {
        let stem = name[:name.length() - 4].to_owned()
        let source = @utf8.decode(@fs.read_file("\{dir}/\{name}").binary())
        @fs.write_file(
          "\{output}/\{group}-\{stem}.json",
          @utf8.encode(expected(source).stringify()),
        )
        count += 1
      }
    }
    println("oracle: wrote \{count} results to \{output}")
  } catch {
    error => {
      eprintln("oracle: \{error}")
      @env.exit(1)
    }
  }
}

///|
fn expected(source : String) -> Json {
  let read = @mermaid.read_diagram(source)
  let result : Map[String, Json] = Map([])
  result["source"] = Json::string(source)
  result["read"] = @codec.encode__diagrams_mermaid__diagram_read_result(read)
  result["print"] = match read.ast {
    Some(ast) =>
      @codec.encode__diagrams_mermaid__diagram_print_result(
        @mermaid.print_diagram(ast),
      )
    None => Json::null()
  }
  result["convert"] = match read.ast {
    None => Json::null()
    Some(ast) => {
      let (name, value) = convert(ast)
      let pair : Map[String, Json] = Map([])
      pair["operation"] = Json::string(name)
      pair["result"] = value
      Json::object(pair)
    }
  }
  result["sequence"] = match read.ast {
    Some(Sequence(diagram)) => {
      let pair : Map[String, Json] = Map([])
      pair["read"] = @codec.encode__diagrams_mermaid__read_result(
        @mermaid.read(source),
      )
      pair["print"] = Json::string(@mermaid.print(diagram))
      Json::object(pair)
    }
    _ => Json::null()
  }
  result["render"] = @codec.encode__diagrams_render__rendered(
    @facade.render_svg(source),
  )
  // The options of design SURF-3, in the order of the Node.js test.
  result["renderDark"] = @codec.encode__diagrams_render__rendered(
    @facade.render_svg(source, mode=Fixed(Dark)),
  )
  result["renderLight"] = @codec.encode__diagrams_render__rendered(
    @facade.render_svg(source, mode=Fixed(Light), id_prefix="doc-"),
  )
  Json::object(result)
}

///|
/// The converter of the family of `ast`, by its JavaScript name, and its result.
fn convert(ast : @mermaid.ParsedDiagram) -> (String, Json) {
  match ast {
    State(d) =>
      (
        "toState",
        @codec.encode__diagrams_mermaid__state_conversion(@mermaid.to_state(d)),
      )
    AgentFlow(d) =>
      (
        "toAgentflow",
        @codec.encode__diagrams_mermaid__agent_flow_conversion(
          @mermaid.to_agentflow(d),
        ),
      )
    Er(d) =>
      (
        "toEr",
        @codec.encode__diagrams_mermaid__er_conversion(@mermaid.to_er(d)),
      )
    Journey(d) =>
      (
        "toJourney",
        @codec.encode__diagrams_mermaid__journey_conversion(
          @mermaid.to_journey(d),
        ),
      )
    Requirement(d) =>
      (
        "toRequirement",
        @codec.encode__diagrams_mermaid__requirement_conversion(
          @mermaid.to_requirement(d),
        ),
      )
    GitGraph(d) =>
      (
        "toGitgraph",
        @codec.encode__diagrams_mermaid__git_graph_conversion(
          @mermaid.to_gitgraph(d),
        ),
      )
    C4(d) =>
      (
        "toC4",
        @codec.encode__diagrams_mermaid__c4_conversion(@mermaid.to_c4(d)),
      )
    Flowchart(d) =>
      (
        "toFlowchart",
        @codec.encode__diagrams_mermaid__flowchart_conversion(
          @mermaid.to_flowchart(d),
        ),
      )
    Sequence(d) =>
      (
        "toSequence",
        @codec.encode__diagrams_mermaid__sequence_conversion(
          @mermaid.to_sequence(d),
        ),
      )
    Swimlane(d) =>
      (
        "toSwimlane",
        @codec.encode__diagrams_mermaid__swimlane_conversion(
          @mermaid.to_swimlane(d),
        ),
      )
    Zenuml(d) =>
      (
        "toZenumlSequence",
        @codec.encode__diagrams_mermaid__zenuml_conversion(
          @mermaid.to_zenuml_sequence(d),
        ),
      )
    Architecture(d) =>
      (
        "toArchitecture",
        @codec.encode__diagrams_mermaid__architecture_conversion(
          @mermaid.to_architecture(d),
        ),
      )
  }
}
