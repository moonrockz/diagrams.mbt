///|
/// Writes the expected result of each operation of the npm package for each fixture.
///
/// Usage: `oracle <output-dir> <fixtures-dir>...`. For each fixture `<dir>/<name>.mmd` it
/// writes `<output-dir>/<dir name>-<name>.json` with the source and the result of each
/// operation in the JSON form of design DATA-1:
///
/// - `read`: `read_diagram` of the source.
/// - `print`: `print_diagram` of the typed tree of `read`, or `null` without a tree.
/// - `toState`: `to_state` of the state tree of `read`, or `null` for another family.
/// - `render`: `render_svg` of the source.
///
/// The oracle calls the MoonBit library directly and does not use the operations of the
/// codec that take and return text, so the Node.js tests compare the package with it.
async fn main {
  let args = @env.args()
  guard args.length() >= 3 else {
    eprintln("Usage: oracle <output-dir> <fixtures-dir>...")
    @env.exit(2)
  }
  let output = args[1]
  try {
    let mut count = 0
    for dir in args[2:] {
      let group = match dir.rev_find("/") {
        Some(slash) => dir[slash + 1:].to_owned()
        None => dir
      }
      let names = @fs.readdir(dir).filter(name => name.has_suffix(".mmd"))
      names.sort()
      for name in names {
        let stem = name[:name.length() - 4].to_owned()
        let source = @utf8.decode(@fs.read_file("\{dir}/\{name}").binary())
        @fs.write_file(
          "\{output}/\{group}-\{stem}.json",
          @utf8.encode(expected(source).stringify()),
        )
        count += 1
      }
    }
    println("oracle: wrote \{count} results to \{output}")
  } catch {
    error => {
      eprintln("oracle: \{error}")
      @env.exit(1)
    }
  }
}

///|
fn expected(source : String) -> Json {
  let read = @mermaid.read_diagram(source)
  let result : Map[String, Json] = Map([])
  result["source"] = Json::string(source)
  result["read"] = @codec.encode__diagrams_mermaid__diagram_read_result(read)
  result["print"] = match read.ast {
    Some(ast) =>
      @codec.encode__diagrams_mermaid__diagram_print_result(
        @mermaid.print_diagram(ast),
      )
    None => Json::null()
  }
  result["toState"] = match read.ast {
    Some(State(diagram)) =>
      @codec.encode__diagrams_mermaid__state_conversion(
        @mermaid.to_state(diagram),
      )
    _ => Json::null()
  }
  result["render"] = @codec.encode__diagrams_render__rendered(
    @facade.render_svg(source),
  )
  Json::object(result)
}
