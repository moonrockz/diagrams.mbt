///|
/// A state diagram with `n` transitions in a chain.
fn chain(n : Int32) -> String {
  let buf = StringBuilder()
  buf.write_string("stateDiagram-v2\n    [*] --> S0\n")
  for i in 0..<n {
    buf.write_string("    S\{i} --> S\{i + 1} : step \{i}\n")
  }
  buf.to_string()
}

///|
/// The cost of the JSON step of design DATA-3 against the read operation. Run with
/// `moon bench --target js -p moonrockz/diagrams-npm/codec`; the results are in
/// apps/npm/MEASUREMENTS.md.
fn measure(b : @bench.T, label : String, source : String) -> Unit {
  let result = @mermaid.read_diagram(source)
  guard result.ast is Some(ast) else { abort("no tree") }
  let tree = @codec.encode__diagrams_mermaid__parsed_diagram(ast).stringify()
  b.bench(name="\{label}: read_diagram", () => {
    b.keep(@mermaid.read_diagram(source))
  })
  b.bench(name="\{label}: encode and stringify the read result", () => {
    b.keep(
      @codec.encode__diagrams_mermaid__diagram_read_result(result).stringify(),
    )
  })
  b.bench(name="\{label}: parse and decode the tree", () => {
    b.keep(
      @codec.decode__diagrams_mermaid__parsed_diagram(
        @json.parse(tree) catch {
          _ => abort("parse")
        },
        Root("tree"),
      ) catch {
        _ => abort("decode")
      },
    )
  })
}

///|
test "measure the JSON step: largest state corpus source" (b : @bench.T) {
  let largest = fixtures().fold(init="", (acc, fixture) => {
    if fixture.1.length() > acc.length() {
      fixture.1
    } else {
      acc
    }
  })
  measure(b, "corpus \{largest.length()} chars", largest)
}

///|
test "measure the JSON step: a chain of 1000 transitions" (b : @bench.T) {
  let source = chain(1000)
  measure(b, "chain \{source.length()} chars", source)
}
