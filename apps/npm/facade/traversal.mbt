///|
pub struct OpenTraversal {
  session : Int32?
  error : String?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub struct TraversalStep {
  observation : @observation.Observation?
  outcome : @observation.Outcome
  error : String?
}

///|
let traversal_sessions : Map[Int32, @observation.Cursor] = Map([])

///|
let traversal_serial : Ref[Int32] = Ref(0)

///|
/// Retain the immutable model once. Tokens never reuse a disposed session.
pub fn open_flowchart_traversal(
  source : String,
  elements_limit~ : Int32 = 100000,
  observations_limit~ : Int32 = 200000,
) -> OpenTraversal {
  if traversal_sessions.length() >= 1024 || traversal_serial.val == 2147483647 {
    return { session: None, error: Some("session-limit"), diagnostics: [], }
  }
  let read = @mermaid.read_diagram(source)
  let diagnostics = read.diagnostics.iter().to_array()
  guard read.ast is Some(Flowchart(ast)) else {
    diagnostics.push(
      @diagrams.Diagnostic::error(
        "observation/invalid-source", "Expected a valid Mermaid flowchart",
      ),
    )
    return {
      session: None,
      error: Some("invalid-flowchart-source"),
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  let converted = @mermaid.to_flowchart(ast)
  diagnostics.append(converted.diagnostics.iter().to_array())
  let diagnostics = ReadOnlyArray::from_array(diagnostics)
  guard converted.flowchart is Some(view) else {
    return {
      session: None,
      error: Some("invalid-flowchart-model"),
      diagnostics,
    }
  }
  match
    @observation.Tree::flowchart(
      view,
      limits=@observation.IndexLimits::new(elements=elements_limit),
    ) {
    Err(error) => { session: None, error: Some(error), diagnostics, }
    Ok(tree) => {
      traversal_serial.val += 1
      let session = traversal_serial.val
      traversal_sessions[session] = tree.cursor(observations_limit~)
      { session: Some(session), error: None, diagnostics, }
    }
  }
}

///|
pub fn next_traversal(
  session : Int32,
  control~ : @observation.Control = Continue,
) -> TraversalStep {
  guard traversal_sessions.get(session) is Some(cursor) else {
    return {
      observation: None,
      outcome: Failed,
      error: Some("closed-session"),
    }
  }
  let observation = cursor.next(control~)
  let outcome = cursor.outcome()
  if outcome != Running {
    traversal_sessions.remove(session)
  }
  { observation, outcome, error: None, }
}

///|
pub fn close_traversal(session : Int32) -> Bool {
  guard traversal_sessions.get(session) is Some(cursor) else { return false }
  cursor.stop()
  traversal_sessions.remove(session)
  true
}

///|
pub struct TraversalBatch {
  observations : ReadOnlyArray[@observation.Observation]
  outcome : @observation.Outcome
  error : String?
}

///|
/// Observational batching only: no consumer control is applied within a batch.
pub fn next_traversal_batch(
  session : Int32,
  count~ : Int32 = 256,
) -> TraversalBatch {
  if count < 1 || count > 4096 {
    close_traversal(session) |> ignore
    return {
      observations: [],
      outcome: Failed,
      error: Some("invalid-batch-size"),
    }
  }
  let observations = []
  for _ in 0..<count {
    let step = next_traversal(session)
    if step.observation is Some(observation) {
      observations.push(observation)
    } else {
      return {
        observations: ReadOnlyArray::from_array(observations),
        outcome: step.outcome,
        error: step.error,
      }
    }
  }
  {
    observations: ReadOnlyArray::from_array(observations),
    outcome: Running,
    error: None,
  }
}
