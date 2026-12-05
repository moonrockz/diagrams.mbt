///|
/// A flowchart reading through the Mermaid facade: the lossless tree, the typed
/// diagram of this kind and the diagnostics. The suite reads as a consumer does.
struct Reading {
  tree : @mermaid.DiagramTree
  ast : @ast.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// Read flowchart source through the facade.
fn read_source_text(
  source : String,
  limits~ : @shared.Limits = @shared.Limits::new(),
) -> Reading {
  let result = @mermaid.read_diagram(source, limits~)
  {
    tree: result.tree,
    ast: match result.ast {
      Some(Flowchart(ast)) => Some(ast)
      _ => None
    },
    diagnostics: result.diagnostics,
  }
}

///|
/// Print a typed flowchart diagram through the facade.
fn print_tree(
  ast : @ast.Diagram,
  limits~ : @shared.Limits = @shared.Limits::new(),
) -> @mermaid.DiagramPrintResult {
  @mermaid.print_diagram(Flowchart(ast), limits~)
}
