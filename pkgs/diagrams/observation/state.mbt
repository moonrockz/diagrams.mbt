///|
/// State diagram elements. Transitions, note targets and region members are references.
#derive(Eq, Debug)
pub(all) enum StateElement {
  Diagram(String)
  Region(@state.Region)
  State(@state.State)
  Note(@state.Note)
  Transition(@state.Transition)
}

///|
pub extend StateElement with Eq::{equal, not_equal}

///|
pub extend StateElement with @debug.Debug::{to_repr}

///|
pub fn StateElement::kind_name(self : StateElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Region(_) => "region"
    State(_) => "state"
    Note(_) => "note"
    Transition(_) => "transition"
  }
}

///|
pub fn StateElement::id(self : StateElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Region(v) => Some(v.id)
    State(v) => Some(v.id)
    Note(v) => Some(v.id)
    Transition(v) => Some(v.id)
  }
}

///|
/// Index a state diagram. Root children are regions without an owner, then
/// transitions. A region belongs to its owning composite state; a state and a
/// note belong to their region, in model order. A repeated identifier fails
/// only when a child names it (`ambiguous-region`, `ambiguous-state`).
pub fn Tree::state(
  view : @state.StateDiagram,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(State(Diagram(view.id)), limits)
  let regions = view.regions.map(region => {
    let index = b.add(
      State(Region(region)),
      span=binding_span(region.origin),
      slot=b.slot("region"),
    )
    b.register("region", region.id, index)
    index
  })
  let states = view.states.map(state => {
    let index = b.add(
      State(State(state)),
      span=binding_span(state.origin),
      slot=b.slot("state"),
    )
    b.register("state", state.id, index)
    index
  })
  let notes = view.notes.map(note => {
    b.add(
      State(Note(note)),
      span=binding_span(note.origin),
      slot=b.slot("note"),
    )
  })
  for transition in view.transitions {
    b.add(
      State(Transition(transition)),
      span=binding_span(transition.origin),
      slot=b.slot("transition"),
    )
    |> ignore
  }
  for i, region in view.regions {
    if region.owner is Some(id) {
      b.own(regions[i], b.container("state", id))
    }
  }
  for i, state in view.states {
    if state.region != "" || b.contains("region", "") {
      b.own(states[i], b.container("region", state.region))
    }
  }
  for i, note in view.notes {
    if note.region != "" || b.contains("region", "") {
      b.own(notes[i], b.container("region", note.region))
    }
  }
  b.finish(revision)
}
