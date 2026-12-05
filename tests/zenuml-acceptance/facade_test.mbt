///|
/// The ZenUML tree of `source`, read through the facade.
struct Reading {
  ast : @ast.Diagram?
}

///|
fn read_zenuml(source : String) -> Reading {
  {
    ast: match @mermaid.read_diagram(source).ast {
      Some(Zenuml(ast)) => Some(ast)
      _ => None
    },
  }
}
