///|
#derive(Eq, Debug)
pub(all) enum JourneyElement {
  Diagram(String)
  Section(String, @journey.Section)
  Task(String, @journey.Task)
}

///|
pub extend JourneyElement with Eq::{equal, not_equal}

///|
pub extend JourneyElement with @debug.Debug::{to_repr}

///|
pub fn JourneyElement::kind_name(self : JourneyElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Section(_, _) => "section"
    Task(_, _) => "task"
  }
}

///|
pub fn JourneyElement::id(self : JourneyElement) -> String? {
  match self {
    Diagram(id) | Section(id, _) | Task(id, _) => Some(id)
  }
}

///|
pub fn Tree::journey(
  view : @journey.Journey,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(Journey(Diagram(view.id)), limits)
  for i, group in view.sections {
    let parent = b.add(
      Journey(Section("section-\{i}", group)),
      slot=b.slot("section"),
    )
    for j, task in group.tasks {
      b.add(Journey(Task("task-\{i}-\{j}", task)), parent~, slot=b.slot("task"))
      |> ignore
    }
  }
  b.finish(revision)
}
