///|
/// The position of the UTF-16 offset `offset` in `source`. Lines and columns
/// start at 1. `\r\n`, `\n` and a single `\r` each end a line.
pub fn position(source : String, offset : Int32) -> @diagrams.Position {
  let mut line = 1
  let mut start = 0
  let mut i = 0
  while i < offset && i < source.length() {
    let c = source.at(i).to_int()
    if c == '\n'.to_int() {
      line += 1
      start = i + 1
    } else if c == '\r'.to_int() {
      if i + 1 < source.length() && source.at(i + 1).to_int() == '\n'.to_int() {
        i += 1
      }
      line += 1
      start = i + 1
    }
    i += 1
  }
  { offset, line, column: offset - start + 1, }
}

///|
/// The span from the UTF-16 offset `start` to `end` in `source`.
pub fn span(source : String, start : Int32, end : Int32) -> @diagrams.Span {
  { start: position(source, start), end: position(source, end), }
}
