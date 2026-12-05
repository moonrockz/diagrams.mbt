///|
/// A state reading through the Mermaid facade: the lossless tree, the typed
/// diagram of this kind and the diagnostics. The suite reads as a consumer does.
struct Reading {
  tree : @mermaid.DiagramTree
  ast : @ast.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
/// Read state source through the facade.
fn read_source_text(
  source : String,
  limits~ : @limits.StateLimits = @limits.StateLimits::new(),
) -> Reading {
  let result = @mermaid.read_diagram(source, state_limits=limits)
  {
    tree: result.tree,
    ast: match result.ast {
      Some(State(ast)) => Some(ast)
      _ => None
    },
    diagnostics: result.diagnostics,
  }
}

///|
/// Print a typed state diagram through the facade.
fn print_tree(
  ast : @ast.Diagram,
  limits~ : @limits.StateLimits = @limits.StateLimits::new(),
) -> @mermaid.DiagramPrintResult {
  @mermaid.print_diagram(State(ast), state_limits=limits)
}
