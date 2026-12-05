///|
/// A architecture reading through the Mermaid facade: the lossless tree, the typed
/// diagram of this kind and the diagnostics. The suite reads as a consumer does.
struct Reading {
  tree : @mermaid.DiagramTree
  ast : @ast.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// Read architecture source through the facade.
fn read_source_text(
  source : String,
  limits~ : @limits.ArchitectureLimits = @limits.ArchitectureLimits::new(),
) -> Reading {
  let result = @mermaid.read_diagram(source, architecture_limits=limits)
  {
    tree: result.tree,
    ast: match result.ast {
      Some(Architecture(ast)) => Some(ast)
      _ => None
    },
    diagnostics: result.diagnostics,
  }
}

///|
/// Print a typed architecture diagram through the facade.
fn print_tree(
  ast : @ast.Diagram,
  limits~ : @limits.ArchitectureLimits = @limits.ArchitectureLimits::new(),
) -> @mermaid.DiagramPrintResult {
  @mermaid.print_diagram(Architecture(ast), architecture_limits=limits)
}
