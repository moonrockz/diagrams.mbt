///|
fn write_indent(out : StringBuilder, depth : Int32) -> Unit {
  for _ in 0..<=depth {
    out.write_string("    ")
  }
}

///|
fn write_args(
  out : StringBuilder,
  args : ReadOnlyArray[@c4_ast.MacroArg],
) -> Unit {
  for i, arg in args {
    if i > 0 {
      out.write_string(", ")
    }
    match arg.name {
      Some(k) => out.write_string("$\{k}=\"\{arg.value}\"")
      None =>
        if i == 0 &&
          !arg.value.contains(" ") &&
          !arg.value.contains(",") &&
          !arg.value.is_empty() {
          out.write_string(arg.value)
        } else {
          out.write_string("\"\{arg.value}\"")
        }
    }
  }
}

///|
pub fn print(
  document : @c4_ast.Document,
  limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> Result[String, ReadOnlyArray[@diagrams.Diagnostic]] {
  let out = StringBuilder()
  if document.front_matter is Some(fm) {
    out.write_string(fm)
  }
  out.write_string(document.header)
  out.write_string("\n")
  let mut depth = 0
  for stmt in document.statements {
    match stmt {
      Title(t, _) => {
        write_indent(out, depth)
        out.write_string("title \{t}\n")
      }
      AccTitle(t, _) => {
        write_indent(out, depth)
        out.write_string("accTitle: \{t}\n")
      }
      AccDescr(d, _) => {
        write_indent(out, depth)
        out.write_string("accDescr: \{d}\n")
      }
      Directive(raw, _) => {
        write_indent(out, depth)
        out.write_string("\{raw}\n")
      }
      Comment(raw, _) => {
        write_indent(out, depth)
        out.write_string("\{raw}\n")
      }
      Error(raw, _) => {
        write_indent(out, depth)
        out.write_string("%% error: \{raw}\n")
      }
      BoundaryOpen(name, args, _) => {
        write_indent(out, depth)
        out.write_string("\{name}(")
        write_args(out, args)
        out.write_string(") {\n")
        depth += 1
      }
      BoundaryClose(_) => {
        if depth > 0 {
          depth -= 1
        }
        write_indent(out, depth)
        out.write_string("}\n")
      }
      MacroCall(name, args, _) => {
        write_indent(out, depth)
        out.write_string("\{name}(")
        write_args(out, args)
        out.write_string(")\n")
      }
    }
  }
  let text = out.to_string()
  if text.length() > limits.output {
    Err([
      @diagrams.Diagnostic::error(
        "mermaid/c4/output-limit", "Printed C4 diagram exceeds output limit",
      ),
    ])
  } else {
    Ok(text)
  }
}
