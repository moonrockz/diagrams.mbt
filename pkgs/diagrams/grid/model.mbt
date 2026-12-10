///|
/// Format-independent grid placement contract shared across diagram families.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "grid/invalid-limit", "grid/invalid-columns", "grid/invalid-gap", "grid/invalid-corner-radius",
  "grid/invalid-coordinate", "grid/coordinate-limit", "grid/cell-limit", "grid/duplicate-placement",
  "grid/unknown-target", "grid/work-limit", "grid/diagnostic-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum HorizontalAlign {
  Start
  Center
  End
}

///|
pub extend HorizontalAlign with Eq::{equal, not_equal}

///|
pub extend HorizontalAlign with @debug.Debug::{to_repr}

///|
pub fn HorizontalAlign::parse(value : String) -> HorizontalAlign? {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "start" | "left" => Some(Start)
    "center" | "middle" => Some(Center)
    "end" | "right" => Some(End)
    _ => None
  }
}

///|
pub fn HorizontalAlign::token(self : HorizontalAlign) -> String {
  match self {
    Start => "start"
    Center => "center"
    End => "end"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum VerticalAlign {
  Start
  Center
  End
}

///|
pub extend VerticalAlign with Eq::{equal, not_equal}

///|
pub extend VerticalAlign with @debug.Debug::{to_repr}

///|
pub fn VerticalAlign::parse(value : String) -> VerticalAlign? {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "start" | "top" => Some(Start)
    "center" | "middle" => Some(Center)
    "end" | "bottom" => Some(End)
    _ => None
  }
}

///|
pub fn VerticalAlign::token(self : VerticalAlign) -> String {
  match self {
    Start => "start"
    Center => "center"
    End => "end"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum GridCurve {
  Linear
  Rounded
}

///|
pub extend GridCurve with Eq::{equal, not_equal}

///|
pub extend GridCurve with @debug.Debug::{to_repr}

///|
pub fn GridCurve::parse(value : String) -> GridCurve? {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "linear" | "elbow" | "sharp" => Some(Linear)
    "rounded" | "round" => Some(Rounded)
    _ => None
  }
}

///|
pub fn GridCurve::token(self : GridCurve) -> String {
  match self {
    Linear => "linear"
    Rounded => "rounded"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum LineHopMode {
  Arc
  Gap
  Off
}

///|
pub extend LineHopMode with Eq::{equal, not_equal}

///|
pub extend LineHopMode with @debug.Debug::{to_repr}

///|
pub fn LineHopMode::parse(value : String) -> LineHopMode? {
  match value.trim(chars=" \t\r\n").to_lower().to_owned() {
    "arc" | "bridge" | "true" => Some(Arc)
    "gap" => Some(Gap)
    "off" | "none" | "false" | "plain" => Some(Off)
    _ => None
  }
}

///|
pub fn LineHopMode::token(self : LineHopMode) -> String {
  match self {
    Arc => "arc"
    Gap => "gap"
    Off => "off"
  }
}

///|
#derive(Eq, Debug)
pub struct CellPlacement {
  row : Int32?
  column : Int32?
  horizontal_align : HorizontalAlign?
  vertical_align : VerticalAlign?
}

///|
pub extend CellPlacement with Eq::{equal, not_equal}

///|
pub extend CellPlacement with @debug.Debug::{to_repr}

///|
pub fn CellPlacement::new(
  row? : Int32,
  column? : Int32,
  horizontal_align? : HorizontalAlign,
  vertical_align? : VerticalAlign,
) -> CellPlacement {
  { row, column, horizontal_align, vertical_align, }
}

///|
pub fn CellPlacement::is_empty(self : CellPlacement) -> Bool {
  self.row == None &&
  self.column == None &&
  self.horizontal_align == None &&
  self.vertical_align == None
}

///|
/// Overlay non-empty fields from `override_value` on top of `self`.
pub fn CellPlacement::merge(
  self : CellPlacement,
  override_value : CellPlacement,
) -> CellPlacement {
  {
    row: match override_value.row {
      Some(v) => Some(v)
      None => self.row
    },
    column: match override_value.column {
      Some(v) => Some(v)
      None => self.column
    },
    horizontal_align: match override_value.horizontal_align {
      Some(v) => Some(v)
      None => self.horizontal_align
    },
    vertical_align: match override_value.vertical_align {
      Some(v) => Some(v)
      None => self.vertical_align
    },
  }
}

///|
#derive(Eq, Debug)
pub struct GridSpec {
  columns : Int32?
  column_gap : Double?
  row_gap : Double?
  curve : GridCurve?
  edge_corner_radius : Double?
  line_hops : LineHopMode?
  placements : ReadOnlyArray[(String, CellPlacement)]
}

///|
pub extend GridSpec with Eq::{equal, not_equal}

///|
pub extend GridSpec with @debug.Debug::{to_repr}

///|
pub fn GridSpec::new(
  columns? : Int32,
  column_gap? : Double,
  row_gap? : Double,
  curve? : GridCurve,
  edge_corner_radius? : Double,
  line_hops? : LineHopMode,
  placements~ : ArrayView[(String, CellPlacement)] = [],
) -> GridSpec {
  {
    columns,
    column_gap,
    row_gap,
    curve,
    edge_corner_radius,
    line_hops,
    placements: ReadOnlyArray::from_iter(placements.iter()),
  }
}

///|
pub fn GridSpec::placement(self : GridSpec, target : String) -> CellPlacement? {
  let mut found : CellPlacement? = None
  for entry in self.placements {
    if entry.0 == target {
      found = Some(entry.1)
    }
  }
  found
}

///|
pub fn GridSpec::with_placements(
  self : GridSpec,
  placements : ArrayView[(String, CellPlacement)],
) -> GridSpec {
  { ..self, placements: ReadOnlyArray::from_iter(placements.iter()), }
}

///|
#derive(Eq, Debug)
pub(all) enum GridPolicy {
  Auto
  Ignore
  Force(GridSpec)
}

///|
pub extend GridPolicy with Eq::{equal, not_equal}

///|
pub extend GridPolicy with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Limits {
  cells : Int32
  max_row : Int32
  max_column : Int32
  depth : Int32
  work : Int32
  diagnostics : Int32
}

///|
pub extend Limits with Eq::{equal, not_equal}

///|
pub extend Limits with @debug.Debug::{to_repr}

///|
pub fn Limits::new(
  cells~ : Int32 = 10000,
  max_row~ : Int32 = 1000,
  max_column~ : Int32 = 1000,
  depth~ : Int32 = 64,
  work~ : Int32 = 1000000,
  diagnostics~ : Int32 = 256,
) -> Limits {
  { cells, max_row, max_column, depth, work, diagnostics, }
}

///|
fn is_valid_non_negative(value : Double) -> Bool {
  !value.is_nan() && !value.is_inf() && value >= 0.0
}

///|
/// Validate one cell placement against explicit bounds.
pub fn validate_placement(
  target : String,
  placement : CellPlacement,
  limits~ : Limits = Limits::new(),
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let findings : Array[@diagrams.Diagnostic] = []
  if limits.max_row <= 0 || limits.max_column <= 0 {
    findings.push(
      @diagrams.Diagnostic::error(
        "grid/invalid-limit", "Grid coordinate limits must be positive",
      ),
    )
    return ReadOnlyArray::from_array(findings)
  }
  if placement.row is Some(row) {
    if row <= 0 {
      findings.push(
        @diagrams.Diagnostic::error(
          "grid/invalid-coordinate",
          "Grid row for '\{target}' must be at least 1, got \{row}",
        ),
      )
    } else if row > limits.max_row {
      findings.push(
        @diagrams.Diagnostic::error(
          "grid/coordinate-limit",
          "Grid row \{row} for '\{target}' exceeds limit \{limits.max_row}",
        ),
      )
    }
  }
  if placement.column is Some(col) {
    if col <= 0 {
      findings.push(
        @diagrams.Diagnostic::error(
          "grid/invalid-coordinate",
          "Grid column for '\{target}' must be at least 1, got \{col}",
        ),
      )
    } else if col > limits.max_column {
      findings.push(
        @diagrams.Diagnostic::error(
          "grid/coordinate-limit",
          "Grid column \{col} for '\{target}' exceeds limit \{limits.max_column}",
        ),
      )
    }
  }
  ReadOnlyArray::from_array(findings)
}

///|
/// Validate a grid specification and optional known target identifiers.
pub fn validate(
  spec : GridSpec,
  known_targets? : ArrayView[String],
  limits~ : Limits = Limits::new(),
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let findings : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  fn push_finding(code : String, message : String) -> Bool {
    if findings.length() >= limits.diagnostics {
      if findings.length() == limits.diagnostics &&
        findings.length() > 0 &&
        findings[findings.length() - 1].code != "grid/diagnostic-limit" {
        findings[findings.length() - 1] = @diagrams.Diagnostic::error(
          "grid/diagnostic-limit", "Grid validation diagnostic limit exceeded",
        )
      }
      return false
    }
    findings.push(@diagrams.Diagnostic::error(code, message))
    true
  }
  if limits.cells <= 0 ||
    limits.max_row <= 0 ||
    limits.max_column <= 0 ||
    limits.depth <= 0 ||
    limits.work <= 0 ||
    limits.diagnostics <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "grid/invalid-limit", "Grid validation limits must be positive",
      ),
    ]
  }
  if spec.columns is Some(cols) {
    if cols <= 0 {
      push_finding(
        "grid/invalid-columns",
        "Grid column count must be at least 1, got \{cols}",
      )
      |> ignore
    } else if cols > limits.max_column {
      push_finding(
        "grid/coordinate-limit",
        "Grid column count \{cols} exceeds limit \{limits.max_column}",
      )
      |> ignore
    }
  }
  if spec.column_gap is Some(gap) && !is_valid_non_negative(gap) {
    push_finding(
      "grid/invalid-gap", "Grid column gap must be a non-negative finite number",
    )
    |> ignore
  }
  if spec.row_gap is Some(gap) && !is_valid_non_negative(gap) {
    push_finding(
      "grid/invalid-gap", "Grid row gap must be a non-negative finite number",
    )
    |> ignore
  }
  if spec.edge_corner_radius is Some(radius) && !is_valid_non_negative(radius) {
    push_finding(
      "grid/invalid-corner-radius", "Grid edge corner radius must be a non-negative finite number",
    )
    |> ignore
  }
  if spec.placements.length() > limits.cells {
    push_finding(
      "grid/cell-limit",
      "Grid placements count \{spec.placements.length()} exceeds limit \{limits.cells}",
    )
    |> ignore
    return ReadOnlyArray::from_array(findings)
  }
  let known : Map[String, Bool]? = match known_targets {
    Some(targets) => {
      let set : Map[String, Bool] = Map([])
      for id in targets {
        work += 1
        if work > limits.work {
          push_finding("grid/work-limit", "Grid validation work limit exceeded")
          |> ignore
          return ReadOnlyArray::from_array(findings)
        }
        set[id] = true
      }
      Some(set)
    }
    None => None
  }
  let seen : Map[String, Bool] = Map([])
  for entry in spec.placements {
    work += 1
    if work > limits.work {
      push_finding("grid/work-limit", "Grid validation work limit exceeded")
      |> ignore
      return ReadOnlyArray::from_array(findings)
    }
    let (target, placement) = entry
    if target.is_empty() {
      if !push_finding(
          "grid/unknown-target", "Grid placement target identifier must not be empty",
        ) {
        break
      }
      continue
    }
    if seen.contains(target) {
      if !push_finding(
          "grid/duplicate-placement",
          "Duplicate grid placement for '\{target}'",
        ) {
        break
      }
    } else {
      seen[target] = true
    }
    if known is Some(set) && !set.contains(target) {
      if !push_finding(
          "grid/unknown-target",
          "Grid placement names unknown target '\{target}'",
        ) {
        break
      }
    }
    for diag in validate_placement(target, placement, limits~) {
      if !push_finding(diag.code, diag.message) {
        return ReadOnlyArray::from_array(findings)
      }
    }
  }
  ReadOnlyArray::from_array(findings)
}
