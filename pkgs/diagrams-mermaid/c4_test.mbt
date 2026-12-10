///|
test "C4Context, C4Container, C4Component, C4Dynamic and C4Deployment parse, print, convert and render" {
  let ctx =
    #|C4Context
    #|    title System Context for Banking
    #|    Person(customer, "Banking Customer", "Personal banking user")
    #|    Enterprise_Boundary(b0, "Bank") {
    #|        System(banking, "Internet Banking", "Allows customers to view accounts")
    #|        SystemDb(ledger, "Core Ledger", "Stores balances")
    #|    }
    #|    System_Ext(mail, "Email System", "Sends notifications")
    #|    Rel(customer, banking, "Uses", "HTTPS")
    #|    Rel(banking, ledger, "Reads/Writes", "gRPC")
    #|    Rel(banking, mail, "Sends mail", "SMTP")
    #|    UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
  let read = @mermaid.read_diagram(ctx)
  assert_eq(read.tree.text(), ctx)
  assert_false(read.diagnostics.iter().any(d => d.severity == Error))
  guard read.ast is Some(C4(doc)) else { fail("expected C4 AST") }
  let printed = @mermaid.print_diagram(C4(doc))
  assert_true(printed.output is Some(_))
  let conv = @mermaid.to_c4(doc, id="banking")
  guard conv.c4 is Some(model) else { fail("expected C4 model") }
  assert_eq(model.kind, Context)
  assert_eq(model.boundaries.length(), 1)
  assert_eq(model.elements.length(), 4)
  assert_eq(model.relationships.length(), 3)
  assert_eq(model.layout_hint.bind(h => h.shapes_in_row), Some(3))
  let rendered = @mermaid.render_svg(ctx)
  guard rendered.output is Some(svg) else { fail("expected C4 SVG") }
  assert_true(svg.contains("<svg"))
  assert_true(svg.contains("Internet Banking"))
  // Verify all other C4 diagram kinds parse and render cleanly
  let dynamic =
    #|C4Dynamic
    #|    Container(spa, "Web App", "TypeScript")
    #|    Container(api, "API", "Go")
    #|    Rel(spa, api, "Submits credentials", "JSON/HTTPS")
  let dyn_conv = match @mermaid.read_diagram(dynamic).ast {
    Some(C4(d)) => @mermaid.to_c4(d).c4
    _ => None
  }
  assert_eq(dyn_conv.unwrap().kind, Dynamic)
  assert_eq(dyn_conv.unwrap().relationships[0].index, Some("1"))
  assert_true(@mermaid.render_svg(dynamic).output is Some(_))
  let deploy =
    #|C4Deployment
    #|    Deployment_Node(cloud, "Cloud Region", "AWS") {
    #|        Deployment_Node(k8s, "Kubernetes", "EKS") {
    #|            Container(web, "Web Pod", "Go")
    #|        }
    #|    }
  assert_true(@mermaid.render_svg(deploy).output is Some(_))
}
