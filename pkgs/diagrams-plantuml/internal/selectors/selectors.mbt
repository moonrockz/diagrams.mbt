///|
/// Read the selectors of the `#highlight` statement lines of a scan. A line
/// that does not parse gives an error with the code `<prefix>/invalid-highlight`.
pub fn read_selectors(
  scan : @envelope.Scan,
  prefix : String,
) -> (Array[@data.Selector], Array[@diagrams.Diagnostic]) {
  let selectors = []
  let diagnostics = []
  for line in scan.lines {
    guard line.role is Statement(node) && node.kind == Highlight else {
      continue
    }
    let span = scan.span(line.offset, line.offset + line.text.length())
    match @data.parse_selector(line.text) {
      Ok(selector) =>
        selectors.push(
          @data.Selector::new(
            selector.segments[:],
            stereotype?=selector.stereotype,
            span~,
          ),
        )
      Err(message) =>
        diagnostics.push(
          @diagrams.Diagnostic::error(
            "\{prefix}/invalid-highlight",
            message,
            span~,
          ),
        )
    }
  }
  (selectors, diagnostics)
}
