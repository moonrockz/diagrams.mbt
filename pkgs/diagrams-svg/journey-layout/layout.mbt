///|
#derive(Eq, Debug)
pub struct Limits {
  width : Int32
  output_bytes : Int32
}

///|
pub fn Limits::new(
  width~ : Int32 = 1000000,
  output_bytes~ : Int32 = 16777216,
) -> Limits {
  { width, output_bytes, }
}

///|
#derive(Eq, Debug)
pub struct Column {
  id : String
  x : Int32
  width : Int32
  task : @journey.Task
  actors : String
}

///|
#derive(Eq, Debug)
pub struct Band {
  x : Int32
  width : Int32
  name : String?
  columns : ReadOnlyArray[Column]
}

///|
#derive(Eq, Debug)
pub struct Geometry {
  width : Int32
  height : Int32
  title : String?
  bands : ReadOnlyArray[Band]
}

///|
fn measure(s : String, size : Int32) -> Int32 {
  @metrics.FontMetrics::from_defaults(
    profile=Monospace,
    font_size=size,
    font_weight=600,
  ).measure(s).width
}

///|
/// Use one common vertical scale for all sections.
pub fn Column::score_y(self : Column) -> Int32 {
  310 - 30 * self.task.score
}

///|
/// Lay out section bands and size each column to both text lines.
pub fn layout(
  model : @journey.Journey,
  limits~ : Limits = Limits::new(),
) -> Result[Geometry, @diagrams.Diagnostic] {
  let diagnostics = model.validate()
  if !diagnostics.is_empty() {
    return Err(diagnostics[0])
  }
  let too_wide = @diagrams.Diagnostic::error(
    "journey/width-limit", "Journey exceeds layout width",
  )
  let maximum = limits.width.max(0).min(10000000)
  let mut x = 24
  let bands = []
  for i, group in model.sections {
    let start = x
    let columns = []
    for j, task in group.tasks {
      let id = "task-\{i}-\{j}"
      let remaining = maximum - x
      if task.label.length() > remaining {
        return Err(too_wide)
      }
      let mut budget = remaining
      for k, actor in task.actors {
        if k > 0 {
          budget -= 2
        }
        if actor.length() > budget {
          return Err(too_wide)
        }
        budget -= actor.length()
      }
      let actors = task.actors.iter().join(", ")
      let width = (measure(task.label, 14).max(measure(actors, 12)) + 40).max(
        144,
      )
      if width > maximum - x {
        return Err(too_wide)
      }
      columns.push(Column::{ id, x, width, task, actors, })
      x += width
    }
    if group.name is Some(name) {
      if name.length() > maximum {
        return Err(too_wide)
      }
      x = x.max(start + measure(name, 14) + 40)
    }
    if x > maximum - 24 {
      return Err(too_wide)
    }
    bands.push(Band::{
      x: start,
      width: x - start,
      name: group.name,
      columns: ReadOnlyArray::from_array(columns),
    })
    x += 8
  }
  let mut width = x + 16
  if model.title is Some(t) {
    if t.length() > maximum {
      return Err(too_wide)
    }
    width = width.max(measure(t, 20) + 48)
  }
  if width > maximum {
    return Err(too_wide)
  }
  Ok({
    width,
    height: 332,
    title: model.title,
    bands: ReadOnlyArray::from_array(bands),
  })
}

///|
/// Check column bounds and the foreground contrast used for the task text.
pub fn check(
  g : Geometry,
  palette : @theme.Palette,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out = []
  let mut last = 0
  for band in g.bands {
    for column in band.columns {
      if column.x < last ||
        column.x + column.width > g.width ||
        column.width < measure(column.task.label, 14) ||
        column.width < measure(column.actors, 12) {
        out.push(@diagrams.Diagnostic::warning("journey/overlap", column.id))
      }
      last = column.x + column.width
    }
  }
  if @theme.contrast(palette.text, palette.bg) < 4.5 {
    out.push(
      @diagrams.Diagnostic::warning("journey/contrast", "Low text contrast"),
    )
  }
  ReadOnlyArray::from_array(out)
}

///|
pub extend Column with Eq::{equal, not_equal}

///|
pub extend Column with @debug.Debug::{to_repr}

///|
pub extend Band with Eq::{equal, not_equal}

///|
pub extend Band with @debug.Debug::{to_repr}

///|
pub extend Limits with Eq::{equal, not_equal}

///|
pub extend Limits with @debug.Debug::{to_repr}

///|
pub extend Geometry with Eq::{equal, not_equal}

///|
pub extend Geometry with @debug.Debug::{to_repr}
