///|
/// Typed structural values. Connections and region members are references, not children.
#derive(Eq, Debug)
pub(all) enum Element {
  Flowchart(String)
  Lane(@flowchart.Lane)
  Group(@flowchart.Group)
  Node(@flowchart.Node)
  Connection(@flowchart.Connection)
  Note(@flowchart.Note)
  Region(@flowchart.Region)
  Branch(@flowchart.Branch)
}

///|
#derive(Eq, Debug)
pub(all) enum Control {
  Continue
  SkipChildren
  Stop
}

///|
#derive(Eq, Debug)
pub(all) enum Outcome {
  Running
  Completed
  Stopped
  LimitExceeded
  Failed
}

///|
#derive(Eq, Debug)
pub(all) enum Phase {
  Enter
  Leave
}

///|
/// Ordinals and paths belong to one Tree. The host binding supplies its owner token.
#derive(Eq, Debug)
pub struct Observation {
  phase : Phase
  ordinal : Int32
  parent : Int32?
  path : ReadOnlyArray[Int32]
  element : Element
  span : @diagrams.Span?
}

///|
priv struct Record {
  element : Element
  parent : Int32?
  children : ReadOnlyArray[Int32]
  span : @diagrams.Span?
}

///|
pub struct Tree {
  priv records : ReadOnlyArray[Record]
}

///|
pub struct Handle {
  priv owner : Tree
  ordinal : Int32
}

///|
pub fn Tree::handle(self : Tree, ordinal : Int32) -> Handle? {
  if ordinal < 0 || ordinal >= self.records.length() {
    None
  } else {
    Some({ owner: self, ordinal, })
  }
}

///|
pub fn Tree::resolve(self : Tree, handle : Handle) -> Element? {
  if physical_equal(self, handle.owner) {
    Some(self.records[handle.ordinal].element)
  } else {
    None
  }
}

///|
/// Build a bounded containment index. Field order is lanes, groups, nodes, notes,
/// connections and regions; branch records are children of their region.
pub fn Tree::flowchart(
  view : @flowchart.Flowchart,
  elements_limit~ : Int32 = 100000,
  work_limit~ : Int32 = 1000000,
) -> Result[Tree, String] {
  let values : Array[Element] = [Flowchart(view.id)]
  let owners : Array[Int32?] = [None]
  let spans : Array[@diagrams.Span?] = [None]
  let lanes : Map[String, Int32] = Map([])
  let groups : Map[String, Int32] = Map([])
  let regions : Map[String, Int32] = Map([])
  let mut overflow = elements_limit < 1 || work_limit < 1
  fn add(value : Element, span : @diagrams.Span?) -> Int32 {
    let index = values.length()
    if index >= elements_limit {
      overflow = true
      return 0
    }
    values.push(value)
    owners.push(Some(0))
    spans.push(span)
    index
  }
  for lane in view.lanes {
    if lanes.contains(lane.id) {
      return Err("ambiguous-lane")
    }
    lanes[lane.id] = add(Lane(lane), None)
  }
  for group in view.groups {
    if groups.contains(group.id) {
      return Err("ambiguous-group")
    }
    groups[group.id] = add(Group(group), None)
  }
  for node in view.nodes {
    add(Node(node), node.origin.map(o => o.span).unwrap_or(None)) |> ignore
  }
  for note in view.notes {
    add(Note(note), note.origin.map(o => o.span).unwrap_or(None)) |> ignore
  }
  for edge in view.connections {
    add(Connection(edge), edge.origin.map(o => o.span).unwrap_or(None))
    |> ignore
  }
  for region in view.regions {
    if regions.contains(region.id) {
      return Err("ambiguous-region")
    }
    regions[region.id] = add(
      Region(region),
      region.origin.map(o => o.span).unwrap_or(None),
    )
    for branch in region.branches {
      let index = add(
        Branch(branch),
        branch.origin.map(o => o.span).unwrap_or(None),
      )
      if !overflow {
        owners[index] = regions.get(region.id)
      }
    }
  }
  if overflow {
    return Err("element-limit")
  }
  for i, value in values {
    let owner = match value {
      Group(group) =>
        match group.parent {
          Some(id) => groups.get(id)
          None => group.lane.map(id => lanes.get(id)).unwrap_or(Some(0))
        }
      Node(node) =>
        match node.groups.last() {
          Some(id) => groups.get(id)
          None => node.lane.map(id => lanes.get(id)).unwrap_or(Some(0))
        }
      Note(note) =>
        match note.groups.last() {
          Some(id) => groups.get(id)
          None => note.lane.map(id => lanes.get(id)).unwrap_or(Some(0))
        }
      Region(region) =>
        region.parent.map(id => regions.get(id)).unwrap_or(Some(0))
      _ => owners[i]
    }
    if i != 0 && owner is None {
      return Err("missing-parent")
    }
    owners[i] = owner
  }
  let mut work = 0
  for i in 1..<values.length() {
    let mut current = owners[i]
    let mut depth = 0
    while current is Some(parent) {
      work += 1
      if work > work_limit {
        return Err("work-limit")
      }
      if parent == i || depth >= values.length() {
        return Err("containment-cycle")
      }
      depth += 1
      current = owners[parent]
    }
  }
  let children : Array[Array[Int32]] = Array::makei(values.length(), _ => [])
  for i, owner in owners {
    if owner is Some(parent) {
      children[parent].push(i)
    }
  }
  Ok({
    records: ReadOnlyArray::from_array(
      values.mapi((i, element) => {
        element,
        parent: owners[i],
        children: ReadOnlyArray::from_array(children[i]),
        span: spans[i],
      }),
    ),
  })
}

///|
priv struct Frame {
  ordinal : Int32
  mut next : Int32
}

///|
pub struct Cursor {
  priv tree : Tree
  priv stack : Array[Frame]
  priv mut pending : Int32?
  priv mut started : Bool
  priv limit : Int32
  priv mut emitted : Int32
  priv mut result : Outcome
}

///|
pub fn Tree::cursor(
  self : Tree,
  observations_limit~ : Int32 = 200000,
) -> Cursor {
  {
    tree: self,
    stack: [],
    pending: Some(0),
    started: false,
    limit: observations_limit,
    emitted: 0,
    result: Running,
  }
}

///|
pub fn Cursor::outcome(self : Cursor) -> Outcome {
  self.result
}

///|
pub fn Cursor::stop(self : Cursor) -> Unit {
  if self.result == Running {
    self.result = Stopped
  }
  self.pending = None
  self.stack.clear()
}

///|
pub fn Cursor::next(
  self : Cursor,
  control~ : Control = Continue,
) -> Observation? {
  if self.result != Running {
    return None
  }
  if control == Stop {
    self.stop()
    return None
  }
  if self.started {
    if self.pending is Some(ordinal) {
      self.pending = None
      self.stack.push({
        ordinal,
        next: if control == SkipChildren {
          self.tree.records[ordinal].children.length()
        } else {
          0
        },
      })
    }
  } else {
    self.started = true
  }
  let pair = if self.pending is Some(ordinal) {
    Some((Enter, ordinal))
  } else if self.stack.last() is Some(frame) {
    let children = self.tree.records[frame.ordinal].children
    if frame.next < children.length() {
      let ordinal = children[frame.next]
      frame.next += 1
      self.pending = Some(ordinal)
      Some((Enter, ordinal))
    } else {
      self.stack.pop() |> ignore
      Some((Leave, frame.ordinal))
    }
  } else {
    None
  }
  guard pair is Some((phase, ordinal)) else {
    self.result = Completed
    return None
  }
  if self.emitted >= self.limit {
    self.stop()
    self.result = LimitExceeded
    return None
  }
  self.emitted += 1
  let record = self.tree.records[ordinal]
  let path = self.stack.map(f => f.ordinal)
  path.push(ordinal)
  Some({
    phase,
    ordinal,
    parent: record.parent,
    path: ReadOnlyArray::from_array(path),
    element: record.element,
    span: record.span,
  })
}

///|
pub fn Tree::walk(
  self : Tree,
  consume : (Observation) -> Control raise?,
  observations_limit~ : Int32 = 200000,
) -> Outcome raise? {
  let cursor = self.cursor(observations_limit~)
  let mut control = Continue
  errdefer cursor.stop()
  while cursor.next(control~) is Some(event) {
    control = consume(event)
  }
  cursor.outcome()
}

///|
pub extend Element with Eq::{equal, not_equal}

///|
pub extend Element with @debug.Debug::{to_repr}

///|
pub extend Control with Eq::{equal, not_equal}

///|
pub extend Control with @debug.Debug::{to_repr}

///|
pub extend Outcome with Eq::{equal, not_equal}

///|
pub extend Outcome with @debug.Debug::{to_repr}

///|
pub extend Phase with Eq::{equal, not_equal}

///|
pub extend Phase with @debug.Debug::{to_repr}

///|
pub extend Observation with Eq::{equal, not_equal}

///|
pub extend Observation with @debug.Debug::{to_repr}
