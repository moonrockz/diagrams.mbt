///|
/// Bounded YAML front-matter and inline metadata decoding for Mermaid 12.4 Grid Layout.
pub struct GridMetadataResult {
  spec : @grid.GridSpec?
  has_non_grid_config : Bool
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
fn json_int(value : Json) -> Int32? {
  match value {
    Number(n, ..) =>
      if n.is_nan() ||
        n.is_inf() ||
        n.floor() != n ||
        n < -2147483648.0 ||
        n > 2147483647.0 {
        None
      } else {
        Some(n.to_int())
      }
    _ => None
  }
}

///|
fn json_double(value : Json) -> Double? {
  match value {
    Number(n, ..) => if n.is_nan() || n.is_inf() { None } else { Some(n) }
    _ => None
  }
}

///|
fn decode_placement_object(
  target : String,
  fields : Map[String, Json],
  diagnostics : Array[@diagrams.Diagnostic],
  limits : @grid.Limits,
) -> @grid.CellPlacement {
  let mut row : Int32? = None
  let mut column : Int32? = None
  let mut h_align : @grid.HorizontalAlign? = None
  let mut v_align : @grid.VerticalAlign? = None
  for entry in fields {
    let (key, val) = entry
    match key {
      "id" => ()
      "row" =>
        match json_int(val) {
          Some(v) => row = Some(v)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-coordinate",
                "Grid row for '\{target}' must be an integer",
              ),
            )
        }
      "column" | "col" =>
        match json_int(val) {
          Some(v) => column = Some(v)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-coordinate",
                "Grid column for '\{target}' must be an integer",
              ),
            )
        }
      "horizontalAlign" | "horizontal_align" | "hAlign" =>
        match val {
          String(s) =>
            match @grid.HorizontalAlign::parse(s) {
              Some(a) => h_align = Some(a)
              None =>
                diagnostics.push(
                  @diagrams.Diagnostic::error(
                    "grid/invalid-align",
                    "Invalid horizontalAlign '\{s}' for '\{target}'",
                  ),
                )
            }
          _ =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-align",
                "horizontalAlign for '\{target}' must be a string",
              ),
            )
        }
      "verticalAlign" | "vertical_align" | "vAlign" =>
        match val {
          String(s) =>
            match @grid.VerticalAlign::parse(s) {
              Some(a) => v_align = Some(a)
              None =>
                diagnostics.push(
                  @diagrams.Diagnostic::error(
                    "grid/invalid-align",
                    "Invalid verticalAlign '\{s}' for '\{target}'",
                  ),
                )
            }
          _ =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-align",
                "verticalAlign for '\{target}' must be a string",
              ),
            )
        }
      _ => ()
    }
  }
  let placement = @grid.CellPlacement::new(
    row?,
    column?,
    horizontal_align?=h_align,
    vertical_align?=v_align,
  )
  for d in @grid.validate_placement(target, placement, limits~) {
    diagnostics.push(d)
  }
  placement
}

///|
/// Extract inline grid placement metadata (`row`, `column`, `horizontalAlign`, `verticalAlign`)
/// from a Mermaid `@{ ... }` node or subgraph metadata list.
pub fn extract_inline_placement(
  target : String,
  entries : ReadOnlyArray[(String, Json)],
  limits~ : @grid.Limits = @grid.Limits::new(),
) -> (@grid.CellPlacement?, ReadOnlyArray[@diagrams.Diagnostic]) {
  let fields : Map[String, Json] = Map([])
  let mut has_grid_key = false
  for entry in entries {
    let (key, val) = entry
    if key == "row" ||
      key == "column" ||
      key == "col" ||
      key == "horizontalAlign" ||
      key == "horizontal_align" ||
      key == "hAlign" ||
      key == "verticalAlign" ||
      key == "vertical_align" ||
      key == "vAlign" {
      has_grid_key = true
      fields[key] = val
    }
  }
  if !has_grid_key {
    return (None, [])
  }
  let diagnostics : Array[@diagrams.Diagnostic] = []
  let placement = decode_placement_object(target, fields, diagnostics, limits)
  (
    if placement.is_empty() {
      None
    } else {
      Some(placement)
    },
    ReadOnlyArray::from_array(diagnostics),
  )
}

///|
/// Parse an inline `@{ ... }` metadata block and extract grid placement fields.
pub fn parse_inline_grid_placement(
  target : String,
  raw : String,
  limits~ : @grid.Limits = @grid.Limits::new(),
) -> (@grid.CellPlacement?, ReadOnlyArray[@diagrams.Diagnostic]) {
  let trimmed = raw.trim(chars=" \t\r\n").to_owned()
  let inner = if trimmed.has_prefix("@{") && trimmed.has_suffix("}") {
    trimmed[2:trimmed.length() - 1].to_owned()
  } else {
    trimmed
  }
  let parsed : Json? = Some(
    @yaml.loads(
      "{" + inner + "}",
      flavor=@yaml.Flavor::new(
        depth=64,
        duplicates=Reject,
        aliases=true,
        budget=100000,
      ),
    ),
  ) catch {
    _ => None
  }
  match parsed {
    Some(Object(obj)) => {
      let entries : Array[(String, Json)] = []
      for kv in obj {
        entries.push(kv)
      }
      extract_inline_placement(
        target,
        ReadOnlyArray::from_array(entries),
        limits~,
      )
    }
    _ => (None, [])
  }
}

///|
/// Strip leading/trailing `---` delimiters from a front-matter block.
fn front_matter_body(front : String) -> String {
  let lines = front.split("\n").map(s => s.to_owned()).to_array()
  let mut start = 0
  let mut end = lines.length()
  while start < end && lines[start].trim(chars=" \t\r").to_owned() == "" {
    start += 1
  }
  if start < end && lines[start].trim(chars=" \t\r").to_owned() == "---" {
    start += 1
  }
  while end > start && lines[end - 1].trim(chars=" \t\r").to_owned() == "" {
    end -= 1
  }
  if end > start && lines[end - 1].trim(chars=" \t\r").to_owned() == "---" {
    end -= 1
  }
  let out = StringBuilder()
  for i in start..<end {
    if i > start {
      out.write_char('\n')
    }
    out.write_string(lines[i])
  }
  out.to_string()
}

///|
/// Decode Mermaid 12.4 `config.layout: grid` and `config.grid.*` from YAML front matter.
pub fn parse_front_matter_grid(
  front : String,
  depth_limit~ : Int32 = 64,
  work_limit~ : Int32 = 100000,
  limits~ : @grid.Limits = @grid.Limits::new(),
) -> GridMetadataResult {
  let body = front_matter_body(front)
  if body.trim(chars=" \t\r\n").to_owned() == "" {
    return { spec: None, has_non_grid_config: false, diagnostics: [], }
  }
  let parsed = Some(
    @yaml.loads(
      body,
      flavor=@yaml.Flavor::new(
        depth=depth_limit,
        duplicates=Reject,
        aliases=true,
        budget=work_limit,
      ),
    ),
  ) catch {
    _ => None
  }
  guard parsed is Some(Object(root)) else {
    return { spec: None, has_non_grid_config: true, diagnostics: [], }
  }
  let mut has_non_grid = false
  for entry in root {
    if entry.0 != "title" && entry.0 != "config" {
      has_non_grid = true
    }
  }
  guard root.get("config") is Some(Object(config)) else {
    return { spec: None, has_non_grid_config: has_non_grid, diagnostics: [], }
  }
  let is_grid = match config.get("layout") {
    Some(String(s)) => s.trim(chars=" \t\r\n").to_lower().to_owned() == "grid"
    _ => false
  }
  for entry in config {
    if entry.0 != "layout" && entry.0 != "grid" {
      has_non_grid = true
    } else if entry.0 == "layout" && !is_grid {
      has_non_grid = true
    }
  }
  if !is_grid {
    return { spec: None, has_non_grid_config: true, diagnostics: [], }
  }
  let diagnostics : Array[@diagrams.Diagnostic] = []
  let mut columns : Int32? = None
  let mut column_gap : Double? = None
  let mut row_gap : Double? = None
  let mut curve : @grid.GridCurve? = None
  let mut edge_corner_radius : Double? = None
  let mut line_hops : @grid.LineHopMode? = None
  let placements : Array[(String, @grid.CellPlacement)] = []
  if config.get("grid") is Some(grid_val) {
    match grid_val {
      Object(grid_obj) =>
        for entry in grid_obj {
          let (key, val) = entry
          match key {
            "columns" =>
              match json_int(val) {
                Some(v) => columns = Some(v)
                None =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-columns", "config.grid.columns must be an integer",
                    ),
                  )
              }
            "columnGap" | "column_gap" =>
              match json_double(val) {
                Some(v) => column_gap = Some(v)
                None =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-gap", "config.grid.columnGap must be a finite number",
                    ),
                  )
              }
            "rowGap" | "row_gap" =>
              match json_double(val) {
                Some(v) => row_gap = Some(v)
                None =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-gap", "config.grid.rowGap must be a finite number",
                    ),
                  )
              }
            "curve" =>
              match val {
                String(s) =>
                  match @grid.GridCurve::parse(s) {
                    Some(c) => curve = Some(c)
                    None =>
                      diagnostics.push(
                        @diagrams.Diagnostic::error(
                          "grid/invalid-curve",
                          "Unsupported config.grid.curve '\{s}'",
                        ),
                      )
                  }
                _ =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-curve", "config.grid.curve must be a string",
                    ),
                  )
              }
            "edgeCornerRadius" | "edge_corner_radius" =>
              match json_double(val) {
                Some(v) => edge_corner_radius = Some(v)
                None =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-corner-radius", "config.grid.edgeCornerRadius must be a finite number",
                    ),
                  )
              }
            "lineHops" | "line_hops" =>
              match val {
                False => line_hops = Some(Off)
                True => line_hops = Some(Arc)
                String(s) =>
                  match @grid.LineHopMode::parse(s) {
                    Some(m) => line_hops = Some(m)
                    None =>
                      diagnostics.push(
                        @diagrams.Diagnostic::error(
                          "grid/invalid-line-hops",
                          "Unsupported config.grid.lineHops '\{s}'",
                        ),
                      )
                  }
                _ =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-line-hops", "config.grid.lineHops must be 'arc', 'gap' or false",
                    ),
                  )
              }
            "placements" =>
              match val {
                Array(items) =>
                  for item in items {
                    match item {
                      Object(obj) =>
                        match obj.get("id") {
                          Some(String(id)) => {
                            let p = decode_placement_object(
                              id, obj, diagnostics, limits,
                            )
                            placements.push((id, p))
                          }
                          _ =>
                            diagnostics.push(
                              @diagrams.Diagnostic::error(
                                "grid/unknown-target", "Each config.grid.placements entry must specify a string id",
                              ),
                            )
                        }
                      _ =>
                        diagnostics.push(
                          @diagrams.Diagnostic::error(
                            "grid/invalid-placement", "Each config.grid.placements entry must be a mapping",
                          ),
                        )
                    }
                  }
                Object(map_items) => {
                  let keys = map_items.keys().to_array()
                  keys.sort_by((a, b) => a.lexical_compare(b))
                  for id in keys {
                    match map_items.get(id) {
                      Some(Object(obj)) => {
                        let p = decode_placement_object(
                          id, obj, diagnostics, limits,
                        )
                        placements.push((id, p))
                      }
                      _ =>
                        diagnostics.push(
                          @diagrams.Diagnostic::error(
                            "grid/invalid-placement",
                            "Placement entry for '\{id}' must be a mapping",
                          ),
                        )
                    }
                  }
                }
                _ =>
                  diagnostics.push(
                    @diagrams.Diagnostic::error(
                      "grid/invalid-placement", "config.grid.placements must be a sequence or mapping",
                    ),
                  )
              }
            _ => has_non_grid = true
          }
        }
      _ =>
        diagnostics.push(
          @diagrams.Diagnostic::error(
            "grid/invalid-config", "config.grid must be a mapping",
          ),
        )
    }
  }
  let spec = @grid.GridSpec::new(
    columns?,
    column_gap?,
    row_gap?,
    curve?,
    edge_corner_radius?,
    line_hops?,
    placements=placements[:],
  )
  for d in @grid.validate(spec, limits~) {
    if !diagnostics.contains(d) {
      diagnostics.push(d)
    }
  }
  {
    spec: if diagnostics.iter().any(d => d.severity == Error) {
      None
    } else {
      Some(spec)
    },
    has_non_grid_config: has_non_grid,
    diagnostics: ReadOnlyArray::from_array(diagnostics),
  }
}
