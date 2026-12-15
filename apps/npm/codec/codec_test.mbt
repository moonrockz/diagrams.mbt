///|
fn field(value : Json, name : String) -> Json {
  guard value is Object(properties) && properties.get(name) is Some(item) else {
    abort("no property \{name}")
  }
  item
}

///|
fn text(value : Json) -> String {
  guard value is String(s) else { abort("not a string") }
  s
}

///|
/// The name and the source of each fixture of an embedded corpus reference.
fn reference_fixtures(
  family : String,
  reference : String,
) -> Array[(String, String)] raise {
  guard field(@json.parse(reference), "fixtures") is Array(items) else {
    abort("no fixtures")
  }
  items.map(item => {
    ("\{family}/\{text(field(item, "name"))}", text(field(item, "source")))
  })
}

///|
/// The state corpus, for the measurements.
fn fixtures() -> Array[(String, String)] raise {
  reference_fixtures("state", @corpus.reference)
}

///|
/// ZenUML sources of the site gallery, which has the only ZenUML examples.
let zenuml_sources : Array[(String, String)] = [
  (
    "zenuml/symbols",
    (
      #|zenuml
      #|title Checkout interaction
      #|@Actor Customer
      #|@EC2 API as "Orders API"
      #|@Lambda Worker
      #|Customer->API.checkout() {
      #|    Worker.process() {
      #|        return done
      #|    }
      #|}
    ),
  ),
  (
    "zenuml/control",
    (
      #|zenuml
      #|A.start() {
      #|  if (ready) {
      #|    B.go()
      #|  } else {
      #|    C.wait()
      #|  }
      #|  while (more) {
      #|    B.next()
      #|  }
      #|  try {
      #|    B.risky()
      #|  } catch (e) {
      #|    A.recover()
      #|  } finally {
      #|    A.close()
      #|  }
      #|}
    ),
  ),
]

///|
/// Each source of each Mermaid family.
fn all_sources() -> Array[(String, String)] raise {
  let sources = []
  sources.append(reference_fixtures("state", @corpus.reference))
  sources.append(reference_fixtures("flowchart", @flowchart_corpus.reference))
  sources.append(reference_fixtures("swimlane", @swimlane_corpus.reference))
  sources.append(
    reference_fixtures("architecture", @architecture_corpus.reference),
  )
  for example in @sequence_corpus.mermaid_12_2_0 {
    sources.push(("sequence/\{example.name}", example.source))
  }
  sources.push(("journey", "journey\nsection Plan\nReview: 4: Owner, Engineer"))
  sources.append(zenuml_sources)
  sources
}

///|
/// The result of the converter of the family of `ast`, through the operation and
/// through the library.
fn conversions(ast : @mermaid.ParsedDiagram, tree : Json) -> (String, String) {
  let value = field(tree, "value").stringify()
  match ast {
    State(d) =>
      (
        @codec.mermaid__to_state(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__state_conversion(
            @mermaid.to_state(d),
          ),
        ),
      )
    AgentFlow(d) =>
      (
        @codec.mermaid__to_agentflow(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__agent_flow_conversion(
            @mermaid.to_agentflow(d),
          ),
        ),
      )
    Er(d) =>
      (
        @codec.mermaid__to_er(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__er_conversion(@mermaid.to_er(d)),
        ),
      )
    Journey(d) =>
      (
        @codec.mermaid__to_journey(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__journey_conversion(
            @mermaid.to_journey(d),
          ),
        ),
      )
    Requirement(d) =>
      (
        @codec.mermaid__to_requirement(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__requirement_conversion(
            @mermaid.to_requirement(d),
          ),
        ),
      )
    GitGraph(d) =>
      (
        @codec.mermaid__to_gitgraph(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__git_graph_conversion(
            @mermaid.to_gitgraph(d),
          ),
        ),
      )
    C4(d) =>
      (
        @codec.mermaid__to_c4(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__c4_conversion(@mermaid.to_c4(d)),
        ),
      )
    Flowchart(d) =>
      (
        @codec.mermaid__to_flowchart(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__flowchart_conversion(
            @mermaid.to_flowchart(d),
          ),
        ),
      )
    Sequence(d) =>
      (
        @codec.mermaid__to_sequence(value),
        @codec.ok(
          @codec.encode__diagrams_mermaid__sequence_conversion(
            @mermaid.to_sequence(d),
          ),
        ),
      )
    Swimlane(d) =>
      (
        @codec.mermaid__to_swimlane(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__swimlane_conversion(
            @mermaid.to_swimlane(d),
          ),
        ),
      )
    Zenuml(d) =>
      (
        @codec.mermaid__to_zenuml_sequence(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__zenuml_conversion(
            @mermaid.to_zenuml_sequence(d),
          ),
        ),
      )
    Architecture(d) =>
      (
        @codec.mermaid__to_architecture(value, "{}"),
        @codec.ok(
          @codec.encode__diagrams_mermaid__architecture_conversion(
            @mermaid.to_architecture(d),
          ),
        ),
      )
  }
}

///|
test "each corpus source of each family reads, prints and converts through the operations as the library does" {
  let sources = all_sources()
  let families : Map[String, Int32] = Map([])
  for item in sources {
    let (name, source) = item
    let library = @mermaid.read_diagram(source)
    let read = @codec.mermaid__read_diagram(source, "{}")
    assert_eq(
      read,
      @codec.ok(@codec.encode__diagrams_mermaid__diagram_read_result(library)),
      msg=name,
    )
    guard library.ast is Some(ast) else { continue }
    // Decode of encode is the same value.
    let encoded = @codec.encode__diagrams_mermaid__parsed_diagram(ast)
    assert_eq(
      @codec.decode__diagrams_mermaid__parsed_diagram(encoded, Root("ast")),
      ast,
      msg=name,
    )
    let kind = text(field(encoded, "kind"))
    families[kind] = families.get(kind).unwrap_or(0) + 1
    // The tree of a read result is the input of print and of the converter.
    let tree = field(field(@json.parse(read), "ok"), "ast")
    assert_eq(
      @codec.mermaid__print_diagram(tree.stringify(), "{}"),
      @codec.ok(
        @codec.encode__diagrams_mermaid__diagram_print_result(
          @mermaid.print_diagram(ast),
        ),
      ),
      msg=name,
    )
    let (actual, expected) = conversions(ast, tree)
    assert_eq(actual, expected, msg=name)
    // The sequence reader and printer of the sequence family.
    guard ast is Sequence(sequence) else { continue }
    let sequence_read = @codec.mermaid__read(source)
    assert_eq(
      sequence_read,
      @codec.ok(
        @codec.encode__diagrams_mermaid__read_result(@mermaid.read(source)),
      ),
      msg=name,
    )
    assert_eq(
      @codec.mermaid__print(field(tree, "value").stringify()),
      @codec.ok(@codec.encode_string(@mermaid.print(sequence))),
      msg=name,
    )
  }
  for
    kind in [
      "State", "Flowchart", "Swimlane", "Architecture", "Sequence", "Zenuml",
    ] {
    assert_true(families.get(kind).unwrap_or(0) >= 2, msg=kind)
  }
}

///|
test "each code list is the library list" {
  assert_eq(
    @codec.mermaid__diagnostic_codes(),
    @codec.ok(
      Json::array(@mermaid.diagnostic_codes.iter().map(Json::string).collect()),
    ),
  )
  assert_eq(
    @codec.mermaid__state_conversion_diagnostic_codes(),
    @codec.ok(
      Json::array(
        @mermaid.state_conversion_diagnostic_codes
        .iter()
        .map(Json::string)
        .collect(),
      ),
    ),
  )
  assert_eq(
    @codec.mermaid__max_metadata_depth(),
    @codec.ok(Json::number(@limits.max_metadata_depth.to_double())),
  )
}

///|
test "options reach the library: a partial limits object and a state id" {
  let source = "stateDiagram-v2\n[*] --> A\nA --> B\nB --> C\n"
  let limited = @codec.mermaid__read_diagram(
    source, "{\"stateLimits\":{\"transitions\":1}}",
  )
  let limits = @limits.StateLimits::new(transitions=1)
  assert_eq(
    limited,
    @codec.ok(
      @codec.encode__diagrams_mermaid__diagram_read_result(
        @mermaid.read_diagram(source, state_limits=limits),
      ),
    ),
  )
  assert_true(limited != @codec.mermaid__read_diagram(source, "{}"))
  let diagram = @codec.encode__diagrams_mermaid_state_ast__diagram(
    match @mermaid.read_diagram(source).ast {
      Some(State(d)) => d
      _ => abort("no state tree")
    },
  ).stringify()
  let converted = @json.parse(
    @codec.mermaid__to_state(diagram, "{\"id\":\"chart\"}"),
  )
  assert_eq(
    field(field(field(converted, "ok"), "state"), "id"),
    Json::string("chart"),
  )
}

///|
test "golden: a tree is plain data with kind discriminants and omitted absent options" {
  let source = "stateDiagram-v2\n[*] --> A\nstate C {\n}\n"
  guard @mermaid.read_diagram(source).ast is Some(ast) else { abort("no tree") }
  inspect(
    @codec.encode__diagrams_mermaid__parsed_diagram(ast).stringify(),
    content=(
      #|{"kind":"State","value":{"header":"stateDiagram-v2","statements":[{"kind":{"kind":"Transition","source":"[*]","target":"A","sourceClasses":[],"targetClasses":[]},"span":{"start":{"offset":16,"line":2,"column":1},"end":{"offset":25,"line":2,"column":10}}},{"kind":{"kind":"Composite","id":"C"},"span":{"start":{"offset":26,"line":3,"column":1},"end":{"offset":35,"line":3,"column":10}}},{"kind":{"kind":"EndComposite"},"span":{"start":{"offset":36,"line":4,"column":1},"end":{"offset":37,"line":4,"column":2}}}],"directives":[]}}
    ),
  )
}

///|
test "golden: an enum without data is a string, and an absent option is omitted" {
  inspect(
    @codec.encode__diagrams__diagnostic({
      code: "state.syntax",
      severity: Warning,
      message: "m",
      span: None,
    }).stringify(),
    content=(
      #|{"code":"state.syntax","severity":"Warning","message":"m"}
    ),
  )
}

///|
test "golden: a tuple is an array, a JSON value stays JSON, and text keeps non-BMP characters" {
  let node : @diagrams_mermaid_swimlane_ast.NodeDecl = {
    id: "a😀",
    label: Some("b"),
    label_kind: "text",
    shape: None,
    metadata: ReadOnlyArray::from_array([
      ("shape", Json::object({ "w": Json::number(2), "x": Json::null() })),
    ]),
    classes: ReadOnlyArray::from_array([]),
    spelling: "a😀[b]",
  }
  let json = @codec.encode__diagrams_mermaid_swimlane_ast__node_decl(node)
  inspect(
    json.stringify(),
    content=(
      #|{"id":"a😀","label":"b","labelKind":"text","metadata":[["shape",{"w":2,"x":null}]],"classes":[],"spelling":"a😀[b]"}
    ),
  )
  assert_eq(
    @codec.decode__diagrams_mermaid_swimlane_ast__node_decl(json, Root("node")),
    node,
  )
}

///|
test "golden: an alternative with one positional value has kind and value" {
  let json = @json.parse("{\"kind\":\"Fixed\",\"value\":\"Dark\"}")
  assert_eq(
    @codec.decode__diagrams_svg__mode(json, Root("mode")),
    @diagrams_svg.Mode::Fixed(Dark),
  )
  assert_eq(
    @codec.decode__diagrams_svg__mode(
      @json.parse("{\"kind\":\"Adaptive\"}"),
      Root("mode"),
    ),
    Adaptive,
  )
}

///|
/// The error of an operation result, as `path: expected`.
fn refusal(result : String) -> String raise {
  let error = field(@json.parse(result), "error")
  "\{text(field(error, "path"))}: \{text(field(error, "expected"))}"
}

///|
test "refusal: each kind of incorrect value names its path" {
  let source = "stateDiagram-v2\n[*] --> A\n"
  let print = (tree : String) => @codec.mermaid__print_diagram(tree, "{}")
  inspect(
    refusal(@codec.mermaid__read_diagram(source, "{\"stateLimit\":{}}")),
    content=(
      #|options.stateLimit: one of the properties "limits", "zenumlLimits", "architectureLimits", "stateLimits", "agentflowLimits", "erLimits", "journeyLimits", "requirementLimits", "gitgraphLimits", "c4Limits"
    ),
  )
  inspect(
    refusal(
      @codec.mermaid__read_diagram(source, "{\"stateLimits\":{\"states\":1.5}}"),
    ),
    content=(
      #|options.stateLimits.states: an integer in the 32-bit signed range
    ),
  )
  inspect(
    refusal(
      @codec.mermaid__read_diagram(source, "{\"stateLimits\":{\"states\":3e9}}"),
    ),
    content=(
      #|options.stateLimits.states: an integer in the 32-bit signed range
    ),
  )
  inspect(
    refusal(@codec.mermaid__read_diagram(source, "[]")),
    content=(
      #|options: an object
    ),
  )
  inspect(
    refusal(print("not json")),
    content=(
      #|parsedDiagram: plain data
    ),
  )
  inspect(
    refusal(print("{\"kind\":\"Gantt\"}")),
    content=(
      #|parsedDiagram.kind: one of "State", "Flowchart", "Sequence", "Swimlane", "Zenuml", "Architecture", "AgentFlow", "Er", "Journey", "Requirement", "GitGraph", "C4"
    ),
  )
  inspect(
    refusal(print("{\"kind\":\"State\",\"value\":{}}")),
    content=(
      #|parsedDiagram.value.statements: a value
    ),
  )
  inspect(
    refusal(print("{\"kind\":\"State\",\"value\":{\"statements\":null}}")),
    content=(
      #|parsedDiagram.value.statements: a value
    ),
  )
  inspect(
    refusal(print("{\"kind\":\"State\",\"value\":{\"statements\":{}}}")),
    content=(
      #|parsedDiagram.value.statements: an array
    ),
  )
  inspect(
    refusal(
      print(
        "{\"kind\":\"State\",\"value\":{\"statements\":[{\"kind\":{\"kind\":\"EndComposite\",\"x\":1},\"span\":{\"start\":{\"offset\":0,\"line\":1,\"column\":1},\"end\":{\"offset\":0,\"line\":1,\"column\":1}}}]}}",
      ),
    ),
    content=(
      #|parsedDiagram.value.statements[0].kind.x: one of the properties "kind"
    ),
  )
  inspect(
    refusal(
      print(
        "{\"kind\":\"State\",\"value\":{\"statements\":[{\"kind\":{\"kind\":\"Direction\",\"value\":1},\"span\":null}]}}",
      ),
    ),
    content=(
      #|parsedDiagram.value.statements[0].kind.value: a string
    ),
  )
  inspect(
    refusal(
      @codec.mermaid__render_svg(
        source, "{\"mode\":{\"kind\":\"Fixed\",\"value\":\"Dim\"}}",
      ),
    ),
    content=(
      #|options.mode.value: one of "Dark", "Light"
    ),
  )
  inspect(
    refusal(@codec.mermaid__render_svg(source, "{\"idPrefix\":true}")),
    content=(
      #|options.idPrefix: a string
    ),
  )
}

///|
test "refusal: a tuple of the wrong length and a number that is not finite" {
  let node = (metadata : String) => {
    try {
      ignore(
        @codec.decode__diagrams_mermaid_swimlane_ast__node_decl(
          @json.parse(
            "{\"id\":\"a\",\"labelKind\":\"text\",\"classes\":[],\"spelling\":\"a\",\"metadata\":\{metadata}}",
          ),
          Root("node"),
        ),
      )
      ""
    } catch {
      @codec.DecodeError(path~, expected~) => "\{path.render()}: \{expected}"
      _ => "not a decode error"
    }
  }
  inspect(
    node("[[\"a\"]]"),
    content=(
      #|node.metadata[0]: an array of 2 values
    ),
  )
  inspect(
    node("[[\"a\",{\"b\":[1e400]}]]"),
    content=(
      #|node.metadata[0][1].b[0]: a finite number
    ),
  )
}

///|
test "a call after an input error gives the correct result" {
  let source = "stateDiagram-v2\n[*] --> A\n"
  ignore(@codec.mermaid__print_diagram("{\"kind\":\"Gantt\"}", "{}"))
  assert_eq(
    @codec.mermaid__read_diagram(source, "{}"),
    @codec.ok(
      @codec.encode__diagrams_mermaid__diagram_read_result(
        @mermaid.read_diagram(source),
      ),
    ),
  )
}

///|
test "golden: a number that is not finite in a JSON value is marked and restored" {
  let value = Json::array([
    Json::number(@double.not_a_number),
    Json::number(@double.infinity),
    Json::number(@double.neg_infinity),
    Json::number(1.5),
  ])
  let encoded = @codec.encode_json(value)
  inspect(
    encoded.stringify(),
    content=(
      #|[{"$nonFinite":"NaN"},{"$nonFinite":"Infinity"},{"$nonFinite":"-Infinity"},1.5]
    ),
  )
  let decoded = @codec.decode_json(encoded, Root("value"))
  guard decoded
    is Array([Number(a, ..), Number(b, ..), Number(c, ..), Number(d, ..)]) else {
    abort("not four numbers")
  }
  assert_true(a.is_nan())
  assert_true(b.is_pos_inf())
  assert_true(c.is_neg_inf())
  assert_eq(d, 1.5)
  let wrong = @json.parse("{\"$nonFinite\":\"Big\"}")
  inspect(
    try {
      ignore(@codec.decode_json(wrong, Root("value")))
      ""
    } catch {
      @codec.DecodeError(path~, expected~) => "\{path.render()}: \{expected}"
    },
    content=(
      #|value.$nonFinite: one of "NaN", "Infinity", "-Infinity"
    ),
  )
}
