///|
/// Text budgets count UTF-16 units. Actors count appearances across tasks.
#derive(Eq, Debug)
pub struct JourneyLimits {
  source : Int32
  output : Int32
  tasks : Int32
  actors : Int32
  sections : Int32
}

///|
pub fn JourneyLimits::new(
  source~ : Int32 = 1048576,
  output~ : Int32 = 1048576,
  tasks~ : Int32 = 10000,
  actors~ : Int32 = 50000,
  sections~ : Int32 = 10000,
) -> JourneyLimits {
  { source, output, tasks, actors, sections, }
}

///|
pub extend JourneyLimits with Eq::{equal, not_equal}

///|
pub extend JourneyLimits with @debug.Debug::{to_repr}
