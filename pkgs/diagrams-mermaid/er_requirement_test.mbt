///|
test "erDiagram lossless CST, AST, print, convert, observation and SVG render" {
  let source =
    #|---
    #|config:
    #|  layout: grid
    #|---
    #|erDiagram
    #|    CUSTOMER["Shop Customer"] {
    #|        uuid id PK "Primary key"
    #|        string email UK
    #|    }
    #|    ORDER {
    #|        uuid id PK
    #|        uuid customer_id FK
    #|    }
    #|    CUSTOMER ||--o{ ORDER : places
    #|    ORDER }|..|{ LINE_ITEM : contains
  let read = @mermaid.read_diagram(source)
  assert_eq(read.tree.text(), source)
  assert_false(read.diagnostics.iter().any(d => d.severity == Error))
  guard read.ast is Some(Er(doc)) else { fail("expected ER AST") }
  let printed = @mermaid.print_diagram(Er(doc))
  assert_true(printed.output is Some(_))
  let conv = @mermaid.to_er(doc, id="shop")
  guard conv.er is Some(model) else { fail("expected ER model") }
  assert_eq(model.entities.length(), 3)
  assert_eq(model.relationships.length(), 2)
  assert_true(model.grid is Some(_))
  assert_eq(model.entities[0].display_name(), "Shop Customer")
  assert_eq(model.entities[0].attributes.length(), 2)
  assert_eq(model.relationships[0].identifying, true)
  assert_eq(model.relationships[1].identifying, false)
  let rendered = @mermaid.render_svg(source)
  guard rendered.output is Some(svg) else { fail("expected ER SVG") }
  assert_true(svg.contains("<svg"))
  assert_true(svg.contains("Shop Customer"))
  assert_true(svg.contains("places"))
}

///|
test "requirementDiagram lossless CST, AST, print, convert and SVG render" {
  let source =
    #|requirementDiagram
    #|    functionalRequirement auth_req {
    #|        id: 1.1
    #|        text: System shall authenticate users
    #|        risk: high
    #|        verifymethod: test
    #|    }
    #|    element auth_service {
    #|        type: service
    #|        docref: docs/auth.md
    #|    }
    #|    auth_service - satisfies -> auth_req
    #|    auth_req <- verifies - auth_suite
  let read = @mermaid.read_diagram(source)
  assert_eq(read.tree.text(), source)
  assert_false(read.diagnostics.iter().any(d => d.severity == Error))
  guard read.ast is Some(Requirement(doc)) else {
    fail("expected Requirement AST")
  }
  let printed = @mermaid.print_diagram(Requirement(doc))
  assert_true(printed.output is Some(_))
  let conv = @mermaid.to_requirement(doc, id="reqs")
  guard conv.requirement is Some(model) else {
    fail("expected Requirement model")
  }
  assert_eq(model.requirements.length(), 1)
  assert_eq(model.elements.length(), 2)
  assert_eq(model.relationships.length(), 2)
  assert_eq(model.relationships[0].source, "auth_service")
  assert_eq(model.relationships[0].target, "auth_req")
  assert_eq(model.relationships[1].source, "auth_suite")
  assert_eq(model.relationships[1].target, "auth_req")
  let rendered = @mermaid.render_svg(source)
  guard rendered.output is Some(svg) else { fail("expected Requirement SVG") }
  assert_true(svg.contains("<svg"))
  assert_true(svg.contains("auth_req"))
  assert_true(svg.contains("satisfies"))
}

///|
test "requirement relationship before declarations does not create duplicate IDs" {
  let source =
    #|requirementDiagram
    #|    svc - satisfies -> req1
    #|    requirement req1 {
    #|        id: 1
    #|        text: Must work
    #|    }
    #|    element svc {
    #|        type: service
    #|    }
  let conv = match @mermaid.read_diagram(source).ast {
    Some(Requirement(doc)) => @mermaid.to_requirement(doc)
    _ => fail("expected Requirement AST")
  }
  assert_eq(conv.diagnostics.length(), 0)
  assert_eq(conv.requirement.unwrap().requirements.length(), 1)
  assert_eq(conv.requirement.unwrap().elements.length(), 1)
  assert_true(@mermaid.render_svg(source).output is Some(_))
}

///|
test "ER and Requirement canonical printers preserve inline grid placements" {
  let er_src =
    #|erDiagram
    #|    CUSTOMER@{ row: 2, column: 3 } {
    #|        uuid id PK
    #|    }
  guard @mermaid.read_diagram(er_src).ast is Some(Er(er_doc)) else {
    fail("expected ER AST")
  }
  let er_printed = @mermaid.print_diagram(Er(er_doc)).output.unwrap()
  assert_true(er_printed.contains("row: 2"))
  assert_true(er_printed.contains("column: 3"))
  guard @mermaid.read_diagram(er_printed).ast is Some(Er(er_doc2)) else {
    fail("expected ER AST roundtrip")
  }
  let ent = @mermaid.to_er(er_doc2).er.unwrap().entities[0]
  assert_eq(ent.placement.bind(p => p.row), Some(2))
  assert_eq(ent.placement.bind(p => p.column), Some(3))

  let req_src =
    #|requirementDiagram
    #|    requirement r1@{ row: 1, column: 2 } {
    #|        id: 1
    #|        text: Ok
    #|    }
    #|    element e1@{ row: 2, column: 2 } {
    #|        type: service
    #|    }
  guard @mermaid.read_diagram(req_src).ast is Some(Requirement(req_doc)) else {
    fail("expected Req AST")
  }
  let req_printed = @mermaid.print_diagram(Requirement(req_doc)).output.unwrap()
  assert_true(req_printed.contains("row: 1"))
  assert_true(req_printed.contains("row: 2"))
  guard @mermaid.read_diagram(req_printed).ast is Some(Requirement(req_doc2)) else {
    fail("expected Req AST roundtrip")
  }
  let req_model = @mermaid.to_requirement(req_doc2).requirement.unwrap()
  assert_eq(req_model.requirements[0].placement.bind(p => p.column), Some(2))
  assert_eq(req_model.elements[0].placement.bind(p => p.row), Some(2))
}
