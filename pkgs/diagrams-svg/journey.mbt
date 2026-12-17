///|
/// Write one element at a time. The byte budget includes the escaped text,
/// root attributes and adaptive stylesheet.
fn paint_journey(
  view : @journey.Journey,
  theme : @theme.Theme,
  mode : Mode,
  limits : @journey_layout.Limits,
  overrides~ : Overrides = Overrides::none(),
) -> @render.Rendered {
  let failed = d => @render.Rendered::failed("image/svg+xml", [d])
  let g = match @journey_layout.layout(view, limits~) {
    Ok(g) => g
    Err(d) => return failed(d)
  }
  let paint : Paint = { theme, mode, }
  let bg = paint.color("bg")
  let fg = paint.color("text")
  let muted = paint.color("muted")
  let accent = paint.color("backend-stroke")
  let out = StringBuilder()
  let mut left = limits.output_bytes
  let put = (text : String) => {
    if left >= 0 {
      left -= @utf8.encode(text).length()
      if left >= 0 {
        out.write_string(text)
      }
    }
  }
  let label = (
    x : Int32,
    y : Int32,
    size : Int32,
    color : String,
    content : String,
  ) => {
    put(
      @writer.to_string(
        @writer.element(
          "text",
          attrs=[
            ("x", x.to_string()),
            ("y", y.to_string()),
            ("font-size", size.to_string()),
            ("fill", color),
            ("text-anchor", "middle"),
          ],
          children=[@writer.text(content)],
        ),
      ),
    )
  }
  put(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \{g.width} \{g.height}\" width=\"\{g.width}\" height=\"\{g.height}\" font-family=\"\{font_stack}\" role=\"img\">",
  )
  put(
    @writer.to_string(
      @writer.element("title", children=[
        @writer.text(g.title.unwrap_or("User journey")),
      ]),
    ),
  )
  if mode == Adaptive {
    put("<style>")
    put(style_sheet(theme))
    put(overrides.css())
    put("</style>")
  }
  put("<rect width=\"100%\" height=\"100%\" fill=\"\{bg}\"/>")
  label(g.width / 2, 34, 20, fg, g.title.unwrap_or("User journey"))
  let mut previous : (Int32, Int32)? = None
  for band in g.bands {
    if left < 0 {
      break
    }
    for col in band.columns {
      if left < 0 {
        break
      }
      let x = col.x + col.width / 2
      let y = col.score_y()
      if previous is Some((px, py)) {
        put(
          "<path d=\"M\{px} \{py}L\{x} \{y}\" stroke=\"\{accent}\" stroke-width=\"2\"/>",
        )
      }
      previous = Some((x, y))
    }
  }
  for i, band in g.bands {
    if left < 0 {
      break
    }
    let color = paint.color(
      if i % 2 == 0 {
        "backend-fill"
      } else {
        "frontend-fill"
      },
    )
    let ink = paint.color(
      if i % 2 == 0 {
        "backend-ink"
      } else {
        "frontend-ink"
      },
    )
    put(
      "<rect x=\"\{band.x}\" y=\"54\" width=\"\{band.width}\" height=\"32\" rx=\"6\" fill=\"\{color}\"/>",
    )
    if band.name is Some(name) {
      label(band.x + band.width / 2, 75, 14, ink, name)
    }
    for row in 0..<5 {
      let y = 160 + row * 30
      put(
        "<path d=\"M\{band.x} \{y}h\{band.width}\" stroke=\"\{muted}\" opacity=\"0.25\" stroke-dasharray=\"3 4\"/>",
      )
    }
    for col in band.columns {
      if left < 0 {
        break
      }
      let x = col.x + col.width / 2
      let y = col.score_y()
      let task = col.task
      let score = "\{task.score}/5"
      let colors = overrides
        .element(col.id)
        .unwrap_or({ fill: None, stroke: None, ink: None, })
      let stroke = colors.stroke.unwrap_or(accent)
      let fill = colors.fill.unwrap_or(bg)
      let text = colors.ink.unwrap_or(fg)
      put("<g data-journey-task=\"\{col.id}\">")
      put(
        @writer.to_string(
          @writer.element("title", children=[
            @writer.text("\{task.label} — \{col.actors} — \{score}"),
          ]),
        ),
      )
      label(x, 111, 14, text, task.label)
      label(x, 131, 12, muted, col.actors)
      put(
        "<circle cx=\"\{x}\" cy=\"\{y}\" r=\"7\" fill=\"\{fill}\" stroke=\"\{stroke}\" stroke-width=\"3\"/>",
      )
      label(x, y + 24, 12, text, score)
      put("</g>")
    }
  }
  put("</svg>")
  if left < 0 {
    return failed(
      @diagrams.Diagnostic::error(
        "journey/render-limit", "SVG byte limit exceeded",
      ),
    )
  }
  @render.Rendered::ok(out.to_string(), "image/svg+xml")
}
