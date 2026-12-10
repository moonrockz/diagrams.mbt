///|
#derive(Eq, Debug)
pub(all) enum EdgeOp {
  Sequence
  ConnectorBinding
}

///|
pub extend EdgeOp with Eq::{equal, not_equal}

///|
pub extend EdgeOp with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) struct MetaEntry {
  key : String
  value : String
}

///|
pub extend MetaEntry with Eq::{equal, not_equal}

///|
pub extend MetaEntry with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) enum StatementKind {
  Flow(id~ : String, label~ : String?, metadata~ : ReadOnlyArray[MetaEntry])
  EndFlow
  Connector(
    id~ : String,
    label~ : String?,
    metadata~ : ReadOnlyArray[MetaEntry],
  )
  Step(
    id~ : String,
    label~ : String?,
    bracket_kind~ : String?,
    metadata~ : ReadOnlyArray[MetaEntry],
  )
  Edge(source~ : String, target~ : String, label~ : String?, op~ : EdgeOp)
  Direction(String)
  Title(String)
  AccTitle(String)
  AccDescription(String)
  Presentation(String)
  Comment(String)
  Invalid(String)
}

///|
pub extend StatementKind with Eq::{equal, not_equal}

///|
pub extend StatementKind with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub(all) struct Statement {
  kind : StatementKind
  span : @diagrams.Span
}

///|
pub extend Statement with Eq::{equal, not_equal}

///|
pub extend Statement with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Diagram {
  header : String
  direction : String?
  statements : ReadOnlyArray[Statement]
  front_matter : String?
  directives : ReadOnlyArray[String]
}

///|
pub fn Diagram::new(
  statements : ArrayView[Statement],
  header~ : String = "agentflow",
  direction? : String,
  front_matter? : String,
  directives~ : ArrayView[String] = [],
) -> Diagram {
  {
    header,
    direction,
    statements: ReadOnlyArray::from_iter(statements.iter()),
    front_matter,
    directives: ReadOnlyArray::from_iter(directives.iter()),
  }
}

///|
pub extend Diagram with Eq::{equal, not_equal}

///|
pub extend Diagram with @debug.Debug::{to_repr}
