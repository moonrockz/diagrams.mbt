///|
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "agentflow/output-limit", "agentflow/invalid-ast",
]

///|
#derive(Eq, Debug)
pub struct PrintResult {
  output : String?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend PrintResult with Eq::{equal, not_equal}

///|
pub extend PrintResult with @debug.Debug::{to_repr}

///|
fn quote_str(s : String) -> String {
  let escaped = s
    .replace_all(old="\\", new="\\\\")
    .replace_all(old="\"", new="\\\"")
    .replace_all(old="\n", new="\\n")
  "\"\{escaped}\""
}

///|
fn format_meta(meta : ReadOnlyArray[@ast.MetaEntry]) -> String {
  if meta.is_empty() {
    return ""
  }
  let out = StringBuilder()
  out.write_string("@{ ")
  for i, entry in meta {
    if i > 0 {
      out.write_string(", ")
    }
    out.write_string(entry.key)
    out.write_string(": ")
    out.write_string(quote_str(entry.value))
  }
  out.write_string(" }")
  out.to_string()
}

///|
pub fn print(
  diagram : @ast.Diagram,
  limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
) -> PrintResult {
  let out = StringBuilder()
  if diagram.front_matter is Some(fm) {
    out.write_string(fm)
    if !fm.has_suffix("\n") {
      out.write_char('\n')
    }
  }
  for dir in diagram.directives {
    out.write_string(dir)
    out.write_char('\n')
  }
  out.write_string(diagram.header)
  if diagram.direction is Some(dir) {
    out.write_char(' ')
    out.write_string(dir)
  }
  out.write_char('\n')
  let mut indent = 1
  for stmt in diagram.statements {
    match stmt.kind {
      EndFlow => {
        if indent > 1 {
          indent -= 1
        }
        out.write_string("  ".repeat(indent))
        out.write_string("end\n")
      }
      Flow(id~, label~, metadata~) => {
        out.write_string("  ".repeat(indent))
        out.write_string("flow ")
        out.write_string(id)
        if label is Some(l) {
          out.write_string("[\{quote_str(l)}]")
        }
        out.write_string(format_meta(metadata))
        out.write_char('\n')
        indent += 1
      }
      Connector(id~, label~, metadata~) => {
        out.write_string("  ".repeat(indent))
        out.write_string("connector ")
        out.write_string(id)
        if label is Some(l) {
          out.write_string("[\{quote_str(l)}]")
        }
        out.write_string(format_meta(metadata))
        out.write_char('\n')
      }
      Step(id~, label~, bracket_kind~, metadata~) => {
        out.write_string("  ".repeat(indent))
        out.write_string(id)
        if label is Some(l) {
          match bracket_kind {
            Some("decision") => out.write_string("{\{quote_str(l)}}")
            Some("input") => out.write_string("[/\{quote_str(l)}/]")
            Some("tool") => out.write_string("[[\{quote_str(l)}]]")
            _ => out.write_string("[\{quote_str(l)}]")
          }
        }
        out.write_string(format_meta(metadata))
        out.write_char('\n')
      }
      Edge(source~, target~, label~, op~) => {
        out.write_string("  ".repeat(indent))
        out.write_string(source)
        match op {
          Sequence =>
            match label {
              Some(l) if !l.is_empty() => out.write_string(" -- \{l} --> ")
              _ => out.write_string(" --> ")
            }
          ConnectorBinding =>
            match label {
              Some(l) if !l.is_empty() => out.write_string(" -. \{l} .- ")
              _ => out.write_string(" -.- ")
            }
        }
        out.write_string(target)
        out.write_char('\n')
      }
      Direction(d) => {
        out.write_string("  ".repeat(indent))
        out.write_string("direction \{d}\n")
      }
      Title(t) => {
        out.write_string("  ".repeat(indent))
        out.write_string("title \{t}\n")
      }
      AccTitle(t) => {
        out.write_string("  ".repeat(indent))
        out.write_string("accTitle: \{t}\n")
      }
      AccDescription(t) => {
        out.write_string("  ".repeat(indent))
        out.write_string("accDescr: \{t}\n")
      }
      Presentation(raw) => {
        out.write_string("  ".repeat(indent))
        out.write_string(raw)
        out.write_char('\n')
      }
      Comment(text) => {
        out.write_string("  ".repeat(indent))
        out.write_string("%% \{text}\n")
      }
      Invalid(_) =>
        return {
          output: None,
          diagnostics: [
            @diagrams.Diagnostic::error(
              "agentflow/invalid-ast", "Cannot print invalid agentflow statement",
            ),
          ],
        }
    }
  }
  let text = out.to_string()
  if text.length() > limits.output {
    {
      output: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "agentflow/output-limit", "Printed agentflow exceeds output limit",
        ),
      ],
    }
  } else {
    { output: Some(text), diagnostics: [], }
  }
}
