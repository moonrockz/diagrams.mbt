///|
/// A score describes the experience of a task, independently of workflow state.
#derive(Eq, Debug)
pub(all) struct Task {
  label : String
  score : Int32
  actors : ReadOnlyArray[String]
}

///|
/// Tasks before the first heading belong to an unnamed opening section.
#derive(Eq, Debug)
pub(all) struct Section {
  name : String?
  tasks : ReadOnlyArray[Task]
}

///|
#derive(Eq, Debug)
pub(all) struct Journey {
  id : String
  title : String?
  sections : ReadOnlyArray[Section]
}

///|
pub fn Journey::new(
  sections : ArrayView[Section],
  title? : String,
  id~ : String = "journey",
) -> Journey {
  { id, title, sections: ReadOnlyArray::from_iter(sections.iter()), }
}

///|
fn blank(s : String) -> Bool {
  s.trim().is_empty() || s.contains("\n") || s.contains("\r")
}

///|
/// Check direct construction and parsed models against the same budgets.
pub fn Journey::validate(
  self : Journey,
  tasks~ : Int32 = 10000,
  actors~ : Int32 = 50000,
  sections~ : Int32 = 10000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let error = (code, message) => @diagrams.Diagnostic::error(code, message)
  if self.sections.length() > sections {
    return [error("journey/section-limit", "Section limit exceeded")]
  }
  if self.title is Some(t) && blank(t) {
    return [error("journey/title", "Expected a nonempty single-line title")]
  }
  let mut count = 0
  let mut people = 0
  for i, section in self.sections {
    if (section.name is None && i != 0) || (section.name is Some(s) && blank(s)) {
      return [error("journey/section", "Expected a section name")]
    }
    for task in section.tasks {
      if count >= tasks {
        return [error("journey/task-limit", "Task limit exceeded")]
      }
      count += 1
      if blank(task.label) {
        return [error("journey/task", "Task \{count} needs a label")]
      }
      if task.score < 1 || task.score > 5 {
        return [
          error(
            "journey/score",
            "Task \{count} needs an integer score from 1 to 5",
          ),
        ]
      }
      if actors < people || task.actors.length() > actors - people {
        return [error("journey/actor-limit", "Actor limit exceeded")]
      }
      people += task.actors.length()
      if task.actors.iter().any(blank) {
        return [error("journey/actor", "Expected an actor name")]
      }
    }
  }
  if count == 0 {
    return [error("journey/empty", "A journey needs a task")]
  }
  []
}

///|
pub extend Task with Eq::{equal, not_equal}

///|
pub extend Task with @debug.Debug::{to_repr}

///|
pub extend Section with Eq::{equal, not_equal}

///|
pub extend Section with @debug.Debug::{to_repr}

///|
pub extend Journey with Eq::{equal, not_equal}

///|
pub extend Journey with @debug.Debug::{to_repr}
