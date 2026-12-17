///|
/// The typed source keeps actor order. Trivia and offsets live in the CST.
#derive(Eq, Debug)
pub(all) struct Document {
  title : String?
  sections : ReadOnlyArray[@journey.Section]
}

///|
/// Return an edited copy. Indices are zero based. Invalid positions leave the
/// document unchanged. The converter and printer check the new score.
pub fn Document::with_score(
  self : Document,
  section : Int32,
  task : Int32,
  score : Int32,
) -> Document {
  guard section >= 0 && section < self.sections.length() else { return self }
  let group = self.sections[section]
  guard task >= 0 && task < group.tasks.length() else { return self }
  let groups = self.sections.iter().to_array()
  let tasks = group.tasks.iter().to_array()
  tasks[task] = { ..tasks[task], score, }
  groups[section] = { ..group, tasks: ReadOnlyArray::from_array(tasks), }
  { ..self, sections: ReadOnlyArray::from_array(groups), }
}

///|
pub extend Document with Eq::{equal, not_equal}

///|
pub extend Document with @debug.Debug::{to_repr}
