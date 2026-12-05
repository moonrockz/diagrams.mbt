///|
/// Appearance roles have both variants; they do not change model color families.
pub(all) struct NodeAppearance {
  dark : @theme.FamilyColors
  light : @theme.FamilyColors
}

///|
pub(all) struct StatusScheme {
  active : NodeAppearance
  selected : NodeAppearance
  warning : NodeAppearance
  failed : NodeAppearance
}

///|
pub fn StatusScheme::from_theme(theme : @theme.Theme) -> StatusScheme {
  fn role(family : @theme.Family) -> NodeAppearance {
    fn colors(p : @theme.Palette) -> @theme.FamilyColors {
      let c = p.family(family)
      {
        ..c,
        ink: @theme.text_shade(c.ink, [
          @theme.over(c.fill, p.bg),
          @theme.over(c.fill, p.mask),
        ]),
      }
    }
    { dark: colors(theme.dark), light: colors(theme.light), }
  }
  {
    active: role(Backend),
    selected: role(Frontend),
    warning: role(Cloud),
    failed: role(Security),
  }
}

///|
priv struct NodePaint {
  fill : String
  stroke : String
  ink : String
}

///|
fn node_paints(
  items : ArrayView[(String, NodeAppearance)],
  mode : Mode,
) -> Map[String, NodePaint] {
  let paints = Map([])
  for i, (id, value) in items {
    paints[id] = match mode {
      Adaptive =>
        {
          fill: "var(--projection-\{i}-fill)",
          stroke: "var(--projection-\{i}-stroke)",
          ink: "var(--projection-\{i}-ink)",
        }
      Fixed(variant) => {
        let c = if variant == Dark { value.dark } else { value.light }
        {
          fill: c.fill.to_css(),
          stroke: c.stroke.to_css(),
          ink: c.ink.to_css(),
        }
      }
    }
  }
  paints
}

///|
fn appearance_styles(
  items : ArrayView[(String, NodeAppearance)],
  selector~ : String = "svg",
) -> String {
  if items.is_empty() {
    return ""
  }
  fn variables(light : Bool) -> String {
    let b = StringBuilder()
    for i, (_, appearance) in items {
      let c = if light { appearance.light } else { appearance.dark }
      for
        (name, color) in [
          ("fill", c.fill),
          ("stroke", c.stroke),
          ("ink", c.ink),
        ] {
        b.write_string("--projection-\{i}-\{name}:\{color.to_css()};")
      }
    }
    b.to_string()
  }
  let dark = variables(false)
  let light = variables(true)
  "\{selector} {\{dark}} @media (prefers-color-scheme: light) { \{selector} {\{light}} } \{selector}[data-theme=\"dark\"] {\{dark}} \{selector}[data-theme=\"light\"] {\{light}}"
}

///|
/// Render the same public projection that a custom renderer can inspect.
pub fn render_flowchart_view(
  view : @projection.FlowchartView,
  theme~ : @theme.Theme = @theme.Theme::classic(),
  mode~ : Mode = Adaptive,
  status_scheme? : StatusScheme,
  id_prefix? : String,
) -> @render.Rendered {
  let scheme = status_scheme.unwrap_or_else(() => {
    StatusScheme::from_theme(theme)
  })
  let appearances = []
  let findings = []
  for visual in view.nodes {
    if visual.status is Some(status) {
      let appearance = match status {
        Active => scheme.active
        Selected => scheme.selected
        Warning => scheme.warning
        Failed => scheme.failed
      }
      appearances.push((visual.node.id, appearance))
      for
        (variant, colors, palette) in [
          (Dark, appearance.dark, theme.dark),
          (Light, appearance.light, theme.light),
        ] {
        if mode == Adaptive || mode == Fixed(variant) {
          if @theme.contrast(colors.ink, @theme.over(colors.fill, palette.bg)) <
            4.5 ||
            @theme.contrast(colors.ink, @theme.over(colors.fill, palette.mask)) <
            4.5 {
            findings.push(
              @diagrams.Diagnostic::warning(
                "projection/contrast",
                "Low contrast for \{visual.key}",
              ),
            )
          }
        }
      }
    }
  }
  let rendered = paint_flowchart(
    view.model,
    theme,
    mode,
    id_prefix,
    @flowchart_layout.Limits::new(),
    appearances=appearances[:],
  )
  findings.append(rendered.diagnostics.iter().to_array())
  match rendered.output {
    Some(output) =>
      @render.Rendered::ok(output, "image/svg+xml", diagnostics=findings[:])
    None => @render.Rendered::failed("image/svg+xml", findings[:])
  }
}
