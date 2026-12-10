///|
#derive(Eq, Debug)
pub(all) struct MacroArg {
  name : String?
  value : String
}

///|
#derive(Eq, Debug)
pub(all) enum Statement {
  MacroCall(String, ReadOnlyArray[MacroArg], @diagrams.Span)
  BoundaryOpen(String, ReadOnlyArray[MacroArg], @diagrams.Span)
  BoundaryClose(@diagrams.Span)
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
  kind : @c4.C4Kind
  header_span : @diagrams.Span?
  statements : ReadOnlyArray[Statement]
}

///|
pub fn Document::new(
  statements : ArrayView[Statement],
  header~ : String = "C4Context",
  kind~ : @c4.C4Kind = Context,
  header_span? : @diagrams.Span,
  front_matter? : String,
) -> Document {
  {
    front_matter,
    header,
    kind,
    header_span,
    statements: ReadOnlyArray::from_iter(statements.iter()),
  }
}

///|
pub extend MacroArg with Eq::{equal, not_equal}

///|
pub extend MacroArg with @debug.Debug::{to_repr}

///|
pub extend Statement with Eq::{equal, not_equal}

///|
pub extend Statement with @debug.Debug::{to_repr}

///|
pub extend Document with Eq::{equal, not_equal}

///|
pub extend Document with @debug.Debug::{to_repr}
