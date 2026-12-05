///|
/// Canonical coordinates have three fractional digits and never use exponent notation.
pub fn svg_number(value : Double) -> String {
  let scaled = (value * 1000.0).round().to_int64()
  if scaled == 0L {
    return "0"
  }
  let negative = scaled < 0L
  let magnitude = if negative { -scaled } else { scaled }
  let whole = magnitude / 1000L
  let fraction = (magnitude % 1000L).to_int()
  let prefix = if negative { "-" } else { "" }
  if fraction == 0 {
    return "\{prefix}\{whole}"
  }
  let digits = "\{if fraction < 100 { "0" } else { "" }}\{if fraction < 10 { "0" } else { "" }}\{fraction}"
  "\{prefix}\{whole}." + digits.trim_end(chars="0").to_owned()
}

///|
/// Canonical derived SVG numbers have at most three fractional digits. Authored
/// supplied coordinates bypass this formatter and keep their exact tokens.
pub fn bounded_svg_number(value : Double) -> String? {
  if value != value || value.abs() > 1000000000000.0 {
    return None
  }
  let magnitude = (value.abs() * 1000.0 + 0.5).floor().to_int64()
  let scaled = if value < 0.0 { -magnitude } else { magnitude }
  if scaled == 0L {
    return Some("0")
  }
  let negative = scaled < 0L
  let magnitude = if negative { -scaled } else { scaled }
  let whole = magnitude / 1000L
  let fraction = (magnitude % 1000L).to_int()
  let prefix = if negative { "-" } else { "" }
  if fraction == 0 {
    return Some("\{prefix}\{whole}")
  }
  let digits = "\{if fraction < 100 { "0" } else { "" }}\{if fraction < 10 { "0" } else { "" }}\{fraction}"
  Some("\{prefix}\{whole}." + digits.trim_end(chars="0").to_owned())
}

///|
pub fn bpmn_activity(kind : @bpmn.NodeKind) -> Bool {
  match kind {
    Task
    | UserTask
    | ServiceTask
    | SendTask
    | ReceiveTask
    | ManualTask
    | BusinessRuleTask
    | ScriptTask
    | SubProcess
    | AdHocSubProcess
    | Transaction
    | CallActivity => true
    _ => false
  }
}

///|
pub fn bpmn_family(kind : @bpmn.NodeKind) -> @theme.Family {
  match kind {
    UserTask | ManualTask => Frontend
    DataObject
    | DataObjectReference
    | DataInput
    | DataOutput
    | DataStore
    | DataStoreReference => Database
    ExclusiveGateway
    | InclusiveGateway
    | ParallelGateway
    | ComplexGateway
    | EventBasedGateway => Cloud
    StartEvent
    | EndEvent
    | IntermediateCatchEvent
    | IntermediateThrowEvent
    | BoundaryEvent => MessageBus
    SendTask | ReceiveTask | Message => MessageBus
    Participant | Lane | Group | TextAnnotation => External
    _ => Backend
  }
}

///|
pub fn shape_family(shape : String) -> @theme.Family {
  match shape {
    "diamond" | "hexagon" | "tri" | "flip-tri" | "notch-pent" => Cloud
    "cylinder" | "h-cyl" | "lin-cyl" | "win-pane" | "bow-rect" => Database
    "circle"
    | "doublecircle"
    | "sm-circ"
    | "fr-circ"
    | "f-circ"
    | "cross-circ" => MessageBus
    "doc" | "docs" | "lin-doc" | "tag-doc" | "flag" => Frontend
    "brace" | "brace-r" | "braces" | "text" => External
    _ => Backend
  }
}

///|
/// Dimensionless route score. An extra crowded point costs 32, a side change
/// costs 4, a bend costs 1, and length is normalized by the measured shape span.
/// Hard feasibility checks always run before this preference cost is used.
pub fn attachment_cost(
  from : Int32,
  to : Int32,
  preferred_from : Int32,
  preferred_to : Int32,
  congestion : Int32,
  bends : Int32,
  length : Double,
  scale : Double,
) -> Double {
  congestion.to_double() * 32.0 +
  (if from == preferred_from { 0.0 } else { 4.0 }) +
  (if to == preferred_to { 0.0 } else { 4.0 }) +
  bends.to_double() +
  length / scale.max(1.0)
}

///|
pub fn flowchart_diagnostics(
  values : ArrayView[@diagrams.Diagnostic],
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  ReadOnlyArray::from_array(
    values.map(d => {
      ..d,
      code: d.code.replace_all(old="swimlane/", new="flowchart/"),
      message: d.message
      .replace_all(old="Swimlane", new="Flowchart")
      .replace_all(old="swimlane", new="flowchart"),
    }),
  )
}

///|
pub fn state_diagnostics(
  values : ArrayView[@diagrams.Diagnostic],
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  ReadOnlyArray::from_array(
    values.map(d => {
      ..d,
      code: d.code
      .replace_all(old="flowchart/", new="state/")
      .replace_all(old="swimlane/", new="state/"),
    }),
  )
}

///|
/// The background of a highlighted row: the cloud family fill over the
/// box fill.
pub fn highlight_background(palette : @theme.Palette) -> @theme.Color {
  @theme.over(palette.cloud.fill, palette.mask)
}

///|
/// The palette for data views. Each ink that a data label uses gets a shade
/// with 4.5:1 contrast on the box fill and on the highlight background.
pub fn data_palette(p : @theme.Palette) -> @theme.Palette {
  let backgrounds = [p.mask, highlight_background(p), p.bg]
  fn shade(c : @theme.Color) -> @theme.Color {
    @theme.text_shade(c, backgrounds)
  }
  fn family(f : @theme.FamilyColors) -> @theme.FamilyColors {
    { ..f, ink: shade(f.ink), }
  }
  {
    ..p,
    text: shade(p.text),
    muted: shade(p.muted),
    frontend: family(p.frontend),
    backend: family(p.backend),
    database: family(p.database),
  }
}

///|
/// The families that participants with no specific kind get, in order.
let cycle : Array[@theme.Family] = [
  Frontend,
  Backend,
  Database,
  Cloud,
  MessageBus,
]

///|
/// The colour family of a participant kind. A participant with no specific
/// kind gets the family at `cycle_index` of a fixed cycle.
pub fn family_of(
  kind : @sequence.ParticipantKind,
  cycle_index : Int32,
) -> @theme.Family {
  match kind {
    Actor | Client => Frontend
    Service | Control => Backend
    Database | Collections | Entity => Database
    Queue => MessageBus
    Boundary => Security
    Resource => Cloud
    Participant => cycle[cycle_index % cycle.length()]
  }
}

///|
/// The families, in the order of the CSS that the renderer writes.
pub let all_families : ReadOnlyArray[@theme.Family] = [
  Frontend,
  Backend,
  Database,
  Cloud,
  Security,
  MessageBus,
  External,
]
