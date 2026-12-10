///|
fn format_name(name : String) -> String {
  if name.contains(" ") || name.contains("-") || name.contains(":") {
    "\"\{name}\""
  } else {
    name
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
  document : @requirement_ast.Document,
  limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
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
      RequirementDecl(kind, name, req_id, text, risk, verify, placement, _) => {
        out.write_string("    \{kind.keyword()} \{format_name(name)}")
        write_placement(out, placement)
        out.write_string(" {\n")
        if req_id is Some(v) {
          out.write_string("        id: \{v}\n")
        }
        if text is Some(v) {
          out.write_string("        text: \{v}\n")
        }
        if risk is Some(r) {
          out.write_string("        risk: \{r.token()}\n")
        }
        if verify is Some(m) {
          out.write_string("        verifymethod: \{m.token()}\n")
        }
        out.write_string("    }\n")
      }
      ElementDecl(name, elem_type, doc_ref, placement, _) => {
        out.write_string("    element \{format_name(name)}")
        write_placement(out, placement)
        out.write_string(" {\n")
        if elem_type is Some(v) {
          out.write_string("        type: \{v}\n")
        }
        if doc_ref is Some(v) {
          out.write_string("        docref: \{v}\n")
        }
        out.write_string("    }\n")
      }
      RelationshipDecl(src, dst, kind, _) =>
        out.write_string(
          "    \{format_name(src)} - \{kind.token()} -> \{format_name(dst)}\n",
        )
    }
  }
  let text = out.to_string()
  if text.length() > limits.output {
    Err([
      @diagrams.Diagnostic::error(
        "mermaid/requirement/output-limit", "Printed Requirement diagram exceeds output limit",
      ),
    ])
  } else {
    Ok(text)
  }
}
