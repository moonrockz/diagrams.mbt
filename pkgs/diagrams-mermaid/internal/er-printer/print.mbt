///|
fn format_id(id : String) -> String {
  if id.contains(" ") || id.contains("-") || id.contains(":") {
    "\"\{id}\""
  } else {
    id
  }
}

///|
fn dir_token(dir : @flowchart.Direction) -> String {
  match dir {
    TB => "TB"
    BT => "BT"
    LR => "LR"
    RL => "RL"
  }
}

///|
fn write_placement(
  out : StringBuilder,
  placement : @grid.CellPlacement?,
) -> Unit {
  guard placement is Some(p) && !p.is_empty() else { return }
  let parts : Array[String] = []
  if p.row is Some(r) {
    parts.push("row: \{r}")
  }
  if p.column is Some(c) {
    parts.push("column: \{c}")
  }
  if p.horizontal_align is Some(h) {
    parts.push("horizontalAlign: \"\{h.token()}\"")
  }
  if p.vertical_align is Some(v) {
    parts.push("verticalAlign: \"\{v.token()}\"")
  }
  if !parts.is_empty() {
    out.write_string("@{ ")
    out.write_string(parts.join(", "))
    out.write_string(" }")
  }
}

///|
pub fn print(
  document : @er_ast.Document,
  limits~ : @limits.ErLimits = @limits.ErLimits::new(),
) -> Result[String, ReadOnlyArray[@diagrams.Diagnostic]] {
  let out = StringBuilder()
  if document.front_matter is Some(fm) {
    out.write_string(fm)
  }
  out.write_string(document.header)
  out.write_string("\n")
  for stmt in document.statements {
    match stmt {
      Direction(d, _) => out.write_string("    direction \{dir_token(d)}\n")
      Title(t, _) => out.write_string("    title \{t}\n")
      AccTitle(t, _) => out.write_string("    accTitle: \{t}\n")
      AccDescr(d, _) => out.write_string("    accDescr: \{d}\n")
      Directive(raw, _) => out.write_string("    \{raw}\n")
      Comment(raw, _) => out.write_string("    \{raw}\n")
      Error(raw, _) => out.write_string("    %% error: \{raw}\n")
      EntityDecl(id, alias_opt, attrs, placement, _) => {
        out.write_string("    ")
        out.write_string(format_id(id))
        if alias_opt is Some(a) {
          out.write_string("[\"\{a}\"]")
        }
        write_placement(out, placement)
        if attrs.is_empty() {
          out.write_string("\n")
        } else {
          out.write_string(" {\n")
          for a in attrs {
            out.write_string("        \{a.type_name} \{a.name}")
            if !a.keys.is_empty() {
              out.write_string(" ")
              for idx, k in a.keys {
                if idx > 0 {
                  out.write_string(",")
                }
                out.write_string(k.token())
              }
            }
            if a.comment is Some(c) {
              out.write_string(" \"\{c}\"")
            }
            out.write_string("\n")
          }
          out.write_string("    }\n")
        }
      }
      RelationshipDecl(left, lc, ident, rc, right, label, _) => {
        let line = if ident { "--" } else { ".." }
        out.write_string(
          "    \{format_id(left)} \{lc.left_token()}\{line}\{rc.right_token()} \{format_id(right)} : \"\{label}\"\n",
        )
      }
    }
  }
  let text = out.to_string()
  if text.length() > limits.output {
    Err([
      @diagrams.Diagnostic::error(
        "mermaid/er/output-limit", "Printed ER diagram exceeds output limit",
      ),
    ])
  } else {
    Ok(text)
  }
}
