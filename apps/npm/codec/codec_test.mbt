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
/// The name and the source of each state corpus fixture.
fn fixtures() -> Array[(String, String)] raise {
  guard field(@json.parse(@corpus.reference), "fixtures") is Array(items) else {
    abort("no fixtures")
  }
  items.map(item => (text(field(item, "name")), text(field(item, "source"))))
}

///|
test "each state corpus source reads, prints and converts through the operations as the library does" {
  let fixtures = fixtures()
  assert_true(fixtures.length() > 50)
  for fixture in fixtures {
    let (name, source) = fixture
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
    guard ast is State(diagram) else { continue }
    assert_eq(
      @codec.mermaid__to_state(field(tree, "value").stringify(), "{}"),
      @codec.ok(
        @codec.encode__diagrams_mermaid__state_conversion(
          @mermaid.to_state(diagram),
        ),
      ),
      msg=name,
    )
  }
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
      #|options.stateLimit: one of the properties "limits", "zenumlLimits", "architectureLimits", "stateLimits"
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
      #|parsedDiagram.kind: one of "State", "Flowchart", "Sequence", "Swimlane", "Zenuml", "Architecture"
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
