///|
#derive(Eq, Debug)
pub(all) struct AttributeDecl {
  type_name : String
  name : String
  keys : ReadOnlyArray[@er.KeyKind]
  comment : String?
  span : @diagrams.Span
}

///|
#derive(Eq, Debug)
pub(all) enum Statement {
  Direction(@flowchart.Direction, @diagrams.Span)
  EntityDecl(
    String,
    String?,
    ReadOnlyArray[AttributeDecl],
    @grid.CellPlacement?,
    @diagrams.Span,
  )
  RelationshipDecl(
    String,
    @er.Cardinality,
    Bool,
    @er.Cardinality,
    String,
    String,
    @diagrams.Span,
  )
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
  header_span : @diagrams.Span?
  statements : ReadOnlyArray[Statement]
}

///|
pub fn Document::new(
  statements : ArrayView[Statement],
  header~ : String = "erDiagram",
  header_span? : @diagrams.Span,
  front_matter? : String,
) -> Document {
  {
    front_matter,
    header,
    header_span,
    statements: ReadOnlyArray::from_iter(statements.iter()),
  }
}

///|
pub extend AttributeDecl with Eq::{equal, not_equal}

///|
pub extend AttributeDecl with @debug.Debug::{to_repr}

///|
pub extend Statement with Eq::{equal, not_equal}

///|
pub extend Statement with @debug.Debug::{to_repr}

///|
pub extend Document with Eq::{equal, not_equal}

///|
pub extend Document with @debug.Debug::{to_repr}
