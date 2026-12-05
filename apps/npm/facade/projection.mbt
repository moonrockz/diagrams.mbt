///|
/// The source-based entry retains parser diagnostics and delegates projection and
/// rendering to the same public functions used by MoonBit consumers.
pub fn render_flowchart_projection(
  source : String,
  overrides~ : ArrayView[@projection.NodeOverride] = [],
  mode? : @svg.Mode,
  id_prefix? : String,
) -> @render.Rendered {
  let read = @mermaid.read_diagram(source)
  let diagnostics = read.diagnostics.iter().to_array()
  guard read.ast is Some(Flowchart(ast)) else {
    diagnostics.push(
      @diagrams.Diagnostic::error(
        "projection/invalid-source", "Expected a valid Mermaid flowchart",
      ),
    )
    return @render.Rendered::failed("image/svg+xml", diagnostics[:])
  }
  let converted = @mermaid.to_flowchart(ast)
  diagnostics.append(converted.diagnostics.iter().to_array())
  guard converted.flowchart is Some(model) else {
    return @render.Rendered::failed("image/svg+xml", diagnostics[:])
  }
  match @projection.flowchart(model, overrides~) {
    Err(error) => {
      diagnostics.push(
        @diagrams.Diagnostic::error("projection/invalid-input", error),
      )
      @render.Rendered::failed("image/svg+xml", diagnostics[:])
    }
    Ok(view) => {
      let rendered = @svg.render_flowchart_view(view, mode?, id_prefix?)
      diagnostics.append(rendered.diagnostics.iter().to_array())
      match rendered.output {
        Some(output) =>
          @render.Rendered::ok(
            output,
            "image/svg+xml",
            diagnostics=diagnostics[:],
          )
        None => @render.Rendered::failed("image/svg+xml", diagnostics[:])
      }
    }
  }
}
