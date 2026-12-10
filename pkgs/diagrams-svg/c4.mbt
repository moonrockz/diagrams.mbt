///|
fn paint_c4(
  view : @c4.C4Diagram,
  theme : @theme.Theme,
  mode : Mode,
  id_prefix : String?,
  limits : @c4_layout.Limits,
  geometry? : @c4_layout.Geometry,
  overrides~ : Overrides = Overrides::none(),
  connectors~ : ConnectorOptions = ConnectorOptions::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> @render.Rendered {
  let active_grid : @grid.GridSpec? = match grid_policy {
    Auto => view.grid
    Ignore => None
    Force(spec) => Some(spec)
  }
  let connectors = effective_grid_connectors(active_grid, connectors)
  if !connector_options_valid(connectors) {
    return @render.Rendered::failed("image/svg+xml", [
      @diagrams.Diagnostic::error(
        "connector/invalid-option", "Invalid connector options",
      ),
    ])
  }
  let limits = limits.with_minimum_approach(connectors.minimum_approach)
  let geometry = match geometry {
    Some(g) => g
    None => {
      let res = @c4_layout.layout(view, limits~, grid_policy~)
      guard res.geometry is Some(g) else {
        return @render.Rendered::failed("image/svg+xml", res.diagnostics[:])
      }
      g
    }
  }
  let graph = geometry.drawing()
  let drawing = graph.drawing()
  let parents : Array[(String, String?)] = []
  for b in view.boundaries {
    parents.push((b.id, b.parent))
  }
  for e in view.elements {
    parents.push((e.id, e.parent))
  }
  paint_swimlane(
    drawing.view,
    theme,
    mode,
    id_prefix,
    @swimlane_layout.Limits::new(
      nodes=limits.nodes,
      edges=limits.relationships,
      depth=limits.depth,
      work=limits.work,
      output_units=limits.output_units,
    ),
    connectors~,
    precomputed=geometry.drawing_result(),
    kind="c4",
    intentional_containment=graph.intentional_containment()[:],
    hidden_containers=graph.hidden_containers()[:],
    parent_overrides=parents[:],
    overrides~,
  )
}

///|
/// Render a standalone C4 diagram using the shared themes and connector options.
pub fn render_c4(
  view : @c4.C4Diagram,
  theme~ : @theme.Theme = @theme.Theme::classic(),
  mode~ : Mode = Adaptive,
  id_prefix? : String,
  limits~ : @c4_layout.Limits = @c4_layout.Limits::new(),
  connectors~ : ConnectorOptions = ConnectorOptions::new(),
  grid_policy~ : @grid.GridPolicy = Auto,
) -> @render.Rendered {
  paint_c4(view, theme, mode, id_prefix, limits, connectors~, grid_policy~)
}
