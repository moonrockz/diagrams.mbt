///|
/// Functions with the signature that the npm package gives, for a library function
/// with a parameter that the binding does not map. The binding generator reads the
/// interface of this package as it reads the interface of a library facade.

///|
/// Render Mermaid source to SVG with the classic theme.
///
/// The library function takes a complete `SvgRenderer`. Its layout limits are types
/// of the `geometry` tier, which the binding does not map, so this function takes
/// only the display mode and the identifier prefix. Without them, the renderer is
/// equal to the default renderer of the library.
pub fn render_svg(
  source : String,
  mode? : @svg.Mode,
  id_prefix? : String,
  grid_policy? : @grid.GridPolicy,
) -> @render.Rendered {
  @mermaid.render_svg(
    source,
    renderer=@svg.SvgRenderer::new(mode?, id_prefix?, grid_policy?),
  )
}
