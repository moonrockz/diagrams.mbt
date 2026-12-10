///|
#derive(Eq, Debug)
pub(all) enum Statement {
  Commit(String?, @gitgraph.CommitType?, String?, @diagrams.Span)
  Branch(String, Int32?, @diagrams.Span)
  Checkout(String, @diagrams.Span)
  Merge(String, String?, @gitgraph.CommitType?, String?, @diagrams.Span)
  CherryPick(String, String?, String?, @diagrams.Span)
  Title(String, @diagrams.Span)
  AccTitle(String, @diagrams.Span)
  AccDescr(String, @diagrams.Span)
  Directive(String, @diagrams.Span)
  Comment(String, @diagrams.Span)
  Error(String, @diagrams.Span)
}

///|
#derive(Eq, Debug)
pub struct Document {
  front_matter : String?
  header : String
  orientation : @gitgraph.Orientation
  header_span : @diagrams.Span?
  statements : ReadOnlyArray[Statement]
}

///|
pub fn Document::new(
  statements : ArrayView[Statement],
  header~ : String = "gitGraph",
  orientation~ : @gitgraph.Orientation = LR,
  header_span? : @diagrams.Span,
  front_matter? : String,
) -> Document {
  {
    front_matter,
    header,
    orientation,
    header_span,
    statements: ReadOnlyArray::from_iter(statements.iter()),
  }
}

///|
pub extend Statement with Eq::{equal, not_equal}

///|
pub extend Statement with @debug.Debug::{to_repr}

///|
pub extend Document with Eq::{equal, not_equal}

///|
pub extend Document with @debug.Debug::{to_repr}
