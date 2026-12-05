///|
/// A decoration of an override, by its local key.
pub(all) struct DecorationData {
  key : String
  decoration : @projection.Decoration
}

///|
/// A partial override as plain data. `ordinal` is the element's ordinal in
/// the observations of the same source; absent properties inherit.
pub(all) struct OverrideData {
  ordinal : Int32
  label : String?
  shape : String?
  status : @projection.Status?
  fill : @projection.Paint?
  stroke : @projection.Paint?
  ink : @projection.Paint?
  hidden : Bool?
  collapsed : Bool?
  decorations : ReadOnlyArray[DecorationData]?
}

///|
/// Colors of one theme variant as CSS colors.
pub struct Swatch {
  fill : String
  stroke : String
  ink : String
}

///|
/// One visual of a projected view, with resolved colors for custom renderers.
pub struct ProjectedVisual {
  key : String
  ordinal : Int32
  role : @projection.Role
  family : String
  kind : String
  id : String?
  label : String?
  shape : String?
  appearance : @projection.Appearance
  decoration : @projection.Decoration?
  hidden : Bool
  collapsed : Bool
  collapsed_into : Int32?
  baseline_dark : Swatch
  baseline_light : Swatch
  composed_dark : Swatch
  composed_light : Swatch
}

///|
pub struct ProjectedView {
  visuals : ReadOnlyArray[ProjectedVisual]
  error : String?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
fn view_of(
  source : String,
  overrides : ArrayView[OverrideData],
  code : String,
) -> Result[@projection.View, Array[@diagrams.Diagnostic]] {
  let (diagram, diagnostics) = source_model(source, code)
  guard diagram is Some(diagram) else { return Err(diagnostics) }
  let model = match @projection.Model::new(diagram) {
    Ok(model) => model
    Err(error) => {
      diagnostics.push(
        @diagrams.Diagnostic::error("projection/invalid-input", error),
      )
      return Err(diagnostics)
    }
  }
  let values = []
  for data in overrides {
    guard model.tree.handle(data.ordinal) is Some(target) else {
      diagnostics.push(
        @diagrams.Diagnostic::error(
          "projection/invalid-input",
          "No element has ordinal \{data.ordinal}",
        ),
      )
      return Err(diagnostics)
    }
    values.push(
      @projection.Override::new(
        target,
        label?=data.label,
        shape?=data.shape,
        status?=data.status,
        fill?=data.fill,
        stroke?=data.stroke,
        ink?=data.ink,
        hidden?=data.hidden,
        collapsed?=data.collapsed,
        decorations=data.decorations
          .unwrap_or([])
          .iter()
          .map(d => (d.key, d.decoration))
          .to_array(),
      ),
    )
  }
  match @projection.apply_overrides(model, values) {
    Ok(view) => Ok(view)
    Err(error) => {
      diagnostics.push(
        @diagrams.Diagnostic::error("projection/invalid-input", error.message()),
      )
      Err(diagnostics)
    }
  }
}

///|
/// Render a Mermaid source with overrides through the same public projection
/// and SVG contracts that MoonBit consumers use. With no overrides the result
/// equals `render_svg`.
pub fn render_projection(
  source : String,
  overrides~ : ArrayView[OverrideData] = [],
  mode? : @svg.Mode,
  id_prefix? : String,
) -> @render.Rendered {
  match view_of(source, overrides, "projection/invalid-source") {
    Err(diagnostics) =>
      @render.Rendered::failed("image/svg+xml", diagnostics[:])
    Ok(view) => {
      let prior = @mermaid.to_diagram(source).diagnostics.iter().to_array()
      let rendered = @svg.SvgRenderer::new(mode?, id_prefix?).render_view(view)
      prior.append(rendered.diagnostics.iter().to_array())
      match rendered.output {
        Some(output) =>
          @render.Rendered::ok(output, "image/svg+xml", diagnostics=prior[:])
        None => @render.Rendered::failed("image/svg+xml", prior[:])
      }
    }
  }
}

///|
fn swatch(colors : @theme.FamilyColors) -> Swatch {
  {
    fill: colors.fill.to_css(),
    stroke: colors.stroke.to_css(),
    ink: colors.ink.to_css(),
  }
}

///|
/// The logical view of a Mermaid source with overrides, resolved against the
/// classic theme, for custom renderers.
pub fn project_view(
  source : String,
  overrides~ : ArrayView[OverrideData] = [],
  mode? : @svg.Mode,
) -> ProjectedView {
  match view_of(source, overrides, "projection/invalid-source") {
    Err(diagnostics) =>
      {
        visuals: [],
        error: Some("invalid-input"),
        diagnostics: ReadOnlyArray::from_array(diagnostics),
      }
    Ok(view) => {
      let scene = @svg.resolve(view, context=@svg.RenderContext::new(mode?))
      let visuals = scene.visuals.map(item => {
        let v = item.visual
        {
          key: v.key,
          ordinal: v.origin.ordinal(),
          role: v.role,
          family: v.element.family(),
          kind: v.element.kind_name(),
          id: v.element.id(),
          label: v.label,
          shape: v.shape,
          appearance: v.appearance,
          decoration: v.decoration,
          hidden: v.hidden,
          collapsed: v.collapsed,
          collapsed_into: v.collapsed_into.map(h => h.ordinal()),
          baseline_dark: swatch(item.baseline.dark),
          baseline_light: swatch(item.baseline.light),
          composed_dark: swatch(item.composed.dark),
          composed_light: swatch(item.composed.light),
        }
      })
      let diagnostics = view.findings.iter().to_array()
      diagnostics.append(scene.findings.iter().to_array())
      {
        visuals,
        error: None,
        diagnostics: ReadOnlyArray::from_array(diagnostics),
      }
    }
  }
}
