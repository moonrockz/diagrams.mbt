///|
fn fmt_branch(name : String) -> String {
  if name.contains(" ") {
    "\"\{name}\""
  } else {
    name
  }
}

///|
pub fn print(
  document : @gitgraph_ast.Document,
  limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
) -> Result[String, ReadOnlyArray[@diagrams.Diagnostic]] {
  let out = StringBuilder()
  if document.front_matter is Some(fm) {
    out.write_string(fm)
  }
  out.write_string(document.header)
  out.write_string("\n")
  for stmt in document.statements {
    match stmt {
      Title(t, _) => out.write_string("    title \{t}\n")
      AccTitle(t, _) => out.write_string("    accTitle: \{t}\n")
      AccDescr(d, _) => out.write_string("    accDescr: \{d}\n")
      Directive(raw, _) => out.write_string("    \{raw}\n")
      Comment(raw, _) => out.write_string("    \{raw}\n")
      Error(raw, _) => out.write_string("    %% error: \{raw}\n")
      Commit(id, ctype, tag, _) => {
        out.write_string("    commit")
        if id is Some(v) {
          out.write_string(" id: \"\{v}\"")
        }
        if ctype is Some(ct) {
          out.write_string(" type: \{ct.token()}")
        }
        if tag is Some(t) {
          out.write_string(" tag: \"\{t}\"")
        }
        out.write_string("\n")
      }
      Branch(name, order, _) => {
        out.write_string("    branch \{fmt_branch(name)}")
        if order is Some(o) {
          out.write_string(" order: \{o}")
        }
        out.write_string("\n")
      }
      Checkout(name, _) =>
        out.write_string("    checkout \{fmt_branch(name)}\n")
      Merge(name, id, ctype, tag, _) => {
        out.write_string("    merge \{fmt_branch(name)}")
        if id is Some(v) {
          out.write_string(" id: \"\{v}\"")
        }
        if ctype is Some(ct) {
          out.write_string(" type: \{ct.token()}")
        }
        if tag is Some(t) {
          out.write_string(" tag: \"\{t}\"")
        }
        out.write_string("\n")
      }
      CherryPick(id, parent, tag, _) => {
        out.write_string("    cherry-pick id: \"\{id}\"")
        if parent is Some(p) {
          out.write_string(" parent: \"\{p}\"")
        }
        if tag is Some(t) {
          out.write_string(" tag: \"\{t}\"")
        }
        out.write_string("\n")
      }
    }
  }
  let text = out.to_string()
  if text.length() > limits.output {
    Err([
      @diagrams.Diagnostic::error(
        "mermaid/gitgraph/output-limit", "Printed GitGraph exceeds output limit",
      ),
    ])
  } else {
    Ok(text)
  }
}
