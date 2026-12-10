///|
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "agentflow/header", "agentflow/syntax", "agentflow/unclosed-flow", "agentflow/unexpected-end",
  "agentflow/source-limit", "agentflow/depth-limit", "agentflow/work-limit", "agentflow/diagnostic-limit",
]

///|
#derive(Eq, Debug)
pub struct ReadResult {
  tree : @cst.Node
  ast : @ast.Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend ReadResult with Eq::{equal, not_equal}

///|
pub extend ReadResult with @debug.Debug::{to_repr}

///|
fn is_ws(c : Int32) -> Bool {
  c == 32 || c == 9 || c == 13 || c == 10
}

///|
fn trim_s(s : String) -> String {
  s.trim(chars=" \t\r\n").to_owned()
}

///|
fn unquote(s : String) -> String {
  let t = trim_s(s)
  if t.length() >= 2 &&
    (
      (t.has_prefix("\"") && t.has_suffix("\"")) ||
      (t.has_prefix("'") && t.has_suffix("'"))
    ) {
    let inner = t.exact_view(start=1, end=t.length() - 1).to_owned()
    inner
    .replace_all(old="\\\"", new="\"")
    .replace_all(old="\\\\", new="\\")
    .replace_all(old="\\n", new="\n")
  } else {
    t
  }
}

///|
fn parse_meta_block(raw : String) -> ReadOnlyArray[@ast.MetaEntry] {
  let t = trim_s(raw)
  let body = if t.has_prefix("@{") && t.has_suffix("}") {
    trim_s(t.exact_view(start=2, end=t.length() - 1).to_owned())
  } else {
    t
  }
  let entries : Array[@ast.MetaEntry] = []
  let mut i = 0
  let len = body.length()
  while i < len {
    while i < len &&
          (is_ws(body.code_unit_at(i).to_int()) || body.code_unit_at(i) == ',') {
      i += 1
    }
    if i >= len {
      break
    }
    let key_start = i
    while i < len &&
          body.code_unit_at(i) != ':' &&
          body.code_unit_at(i) != ',' &&
          body.code_unit_at(i) != '\n' {
      i += 1
    }
    let key = trim_s(body.exact_view(start=key_start, end=i).to_owned())
    if i >= len || body.code_unit_at(i) != ':' {
      while i < len &&
            body.code_unit_at(i) != ',' &&
            body.code_unit_at(i) != '\n' {
        i += 1
      }
      continue
    }
    i += 1
    while i < len && is_ws(body.code_unit_at(i).to_int()) {
      i += 1
    }
    let val_start = i
    let mut in_quote : UInt16 = 0
    let mut escaped = false
    while i < len {
      let cu = body.code_unit_at(i)
      if escaped {
        escaped = false
        i += 1
        continue
      }
      if in_quote != 0 {
        if cu == '\\' {
          escaped = true
        } else if cu == in_quote {
          in_quote = 0
        }
        i += 1
        continue
      }
      if cu == '"' || cu == '\'' {
        in_quote = cu
        i += 1
        continue
      }
      if cu == ',' || cu == '\n' {
        break
      }
      i += 1
    }
    let val = unquote(body.exact_view(start=val_start, end=i).to_owned())
    if !key.is_empty() {
      entries.push({ key: unquote(key), value: val, })
    }
  }
  ReadOnlyArray::from_array(entries)
}

///|
fn split_meta(text : String) -> (String, ReadOnlyArray[@ast.MetaEntry]) {
  // Find `@{` outside quotes
  let mut in_quote : UInt16 = 0
  let mut escaped = false
  let len = text.length()
  for i in 0..<len {
    let cu = text.code_unit_at(i)
    if escaped {
      escaped = false
      continue
    }
    if in_quote != 0 {
      if cu == '\\' {
        escaped = true
      } else if cu == in_quote {
        in_quote = 0
      }
      continue
    }
    if cu == '"' || cu == '\'' {
      in_quote = cu
      continue
    }
    if cu == '@' && i + 1 < len && text.code_unit_at(i + 1) == '{' {
      let head = trim_s(text.exact_view(start=0, end=i).to_owned())
      let tail = trim_s(text.exact_view(start=i).to_owned())
      return (head, parse_meta_block(tail))
    }
  }
  (trim_s(text), [])
}

///|
fn parse_node_head(
  raw : String,
) -> (String, String?, String?, ReadOnlyArray[@ast.MetaEntry])? {
  let (head, meta) = split_meta(raw)
  if head.is_empty() {
    return None
  }
  // Scan identifier up to bracket or space
  let len = head.length()
  let mut i = 0
  while i < len {
    let cu = head.code_unit_at(i)
    if cu == '[' || cu == '{' || cu == '(' || is_ws(cu.to_int()) {
      break
    }
    i += 1
  }
  let id = head.exact_view(start=0, end=i).to_owned()
  if id.is_empty() {
    return None
  }
  let rest = trim_s(head.exact_view(start=i).to_owned())
  if rest.is_empty() {
    return Some((id, None, None, meta))
  }
  if rest.has_prefix("[/") && rest.has_suffix("/]") && rest.length() >= 4 {
    let label = unquote(
      rest.exact_view(start=2, end=rest.length() - 2).to_owned(),
    )
    return Some((id, Some(label), Some("input"), meta))
  }
  if rest.has_prefix("[\\") && rest.has_suffix("\\]") && rest.length() >= 4 {
    let label = unquote(
      rest.exact_view(start=2, end=rest.length() - 2).to_owned(),
    )
    return Some((id, Some(label), Some("input"), meta))
  }
  if rest.has_prefix("[[") && rest.has_suffix("]]") && rest.length() >= 4 {
    let label = unquote(
      rest.exact_view(start=2, end=rest.length() - 2).to_owned(),
    )
    return Some((id, Some(label), Some("tool"), meta))
  }
  if rest.has_prefix("[") && rest.has_suffix("]") && rest.length() >= 2 {
    let label = unquote(
      rest.exact_view(start=1, end=rest.length() - 1).to_owned(),
    )
    return Some((id, Some(label), Some("task"), meta))
  }
  if rest.has_prefix("{") && rest.has_suffix("}") && rest.length() >= 2 {
    let label = unquote(
      rest.exact_view(start=1, end=rest.length() - 1).to_owned(),
    )
    return Some((id, Some(label), Some("decision"), meta))
  }
  if rest.has_prefix("(") && rest.has_suffix(")") && rest.length() >= 2 {
    let label = unquote(
      rest.exact_view(start=1, end=rest.length() - 1).to_owned(),
    )
    return Some((id, Some(label), Some("task"), meta))
  }
  Some((id, Some(unquote(rest)), None, meta))
}

///|
/// Find the next edge operator outside quotes/brackets/`@{...}`.
/// Returns `(op_start, op_end, op_kind, label?)`.
fn find_edge_op(
  text : String,
  start_from : Int32,
) -> (Int32, Int32, @ast.EdgeOp, String?)? {
  let len = text.length()
  let mut in_quote : UInt16 = 0
  let mut escaped = false
  let mut bracket_depth = 0
  let mut brace_depth = 0
  let mut i = start_from
  while i < len {
    let cu = text.code_unit_at(i)
    if escaped {
      escaped = false
      i += 1
      continue
    }
    if in_quote != 0 {
      if cu == '\\' {
        escaped = true
      } else if cu == in_quote {
        in_quote = 0
      }
      i += 1
      continue
    }
    if cu == '"' || cu == '\'' {
      in_quote = cu
      i += 1
      continue
    }
    if cu == '[' || cu == '(' {
      bracket_depth += 1
      i += 1
      continue
    }
    if cu == ']' || cu == ')' {
      if bracket_depth > 0 {
        bracket_depth -= 1
      }
      i += 1
      continue
    }
    if cu == '{' {
      brace_depth += 1
      i += 1
      continue
    }
    if cu == '}' {
      if brace_depth > 0 {
        brace_depth -= 1
      }
      i += 1
      continue
    }
    if bracket_depth == 0 && brace_depth == 0 {
      let rest = text.exact_view(start=i)
      // `-->|label|`
      if rest.has_prefix("-->") {
        let mut op_end = i + 3
        let mut label : String? = None
        let after = text.exact_view(start=op_end)
        if after.has_prefix("|") {
          if after.exact_view(start=1).find("|") is Some(close) {
            label = Some(
              trim_s(after.exact_view(start=1, end=1 + close).to_owned()),
            )
            op_end = op_end + 2 + close
          }
        }
        return Some((i, op_end, Sequence, label))
      }
      // `-- label -->`
      if rest.has_prefix("-- ") {
        if rest.exact_view(start=3).find("-->") is Some(close) {
          let label = trim_s(rest.exact_view(start=3, end=3 + close).to_owned())
          return Some((i, i + 3 + close + 3, Sequence, Some(label)))
        }
      }
      // `-. label .-` or `-.-` or `-.->`
      if rest.has_prefix("-.->") {
        return Some((i, i + 4, ConnectorBinding, None))
      }
      if rest.has_prefix("-.-") {
        return Some((i, i + 3, ConnectorBinding, None))
      }
      if rest.has_prefix("-. ") {
        if rest.exact_view(start=3).find(".-") is Some(close) {
          let mut op_end = i + 3 + close + 2
          if op_end < len && text.code_unit_at(op_end) == '>' {
            op_end += 1
          }
          let label = trim_s(rest.exact_view(start=3, end=3 + close).to_owned())
          return Some((i, op_end, ConnectorBinding, Some(label)))
        }
      }
    }
    i += 1
  }
  None
}

///|
/// Read a Mermaid `agentflow` or `agentflow-beta` diagram into lossless CST and typed AST.
pub fn read(
  source : String,
  limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
) -> ReadResult {
  if source.length() > limits.source {
    return {
      tree: @cst.Node::new([{ kind: Error, text: source, offset: 0, }]),
      ast: None,
      diagnostics: [
        @diagrams.Diagnostic::error(
          "agentflow/source-limit", "AgentFlow source exceeds configured limit",
        ),
      ],
    }
  }
  let tokens : Array[@cst.Token] = []
  let statements : Array[@ast.Statement] = []
  let diagnostics : Array[@diagrams.Diagnostic] = []
  let directives : Array[String] = []
  let mut front_matter : String? = None
  let mut header : String? = None
  let mut direction : String? = None
  let mut work = 0
  let mut flow_depth = 0
  let flow_open_spans : Array[@diagrams.Span] = []

  fn add_diag(code : String, msg : String, span : @diagrams.Span?) {
    if diagnostics.length() < limits.diagnostics {
      diagnostics.push(@diagrams.Diagnostic::error(code, msg, span?))
    } else if diagnostics.length() > 0 &&
      diagnostics[diagnostics.length() - 1].code != "agentflow/diagnostic-limit" {
      diagnostics[diagnostics.length() - 1] = @diagrams.Diagnostic::error(
        "agentflow/diagnostic-limit", "Diagnostic limit exceeded",
      )
    }
  }

  // Split source into logical line slices preserving exact offsets and newlines
  let len = source.length()
  let mut pos = 0
  let mut in_front = false
  let mut front_start = 0
  let mut meta_acc = ""
  let mut meta_start = 0
  let mut meta_braces = 0

  fn brace_delta(s : String) -> Int32 {
    let mut in_q : UInt16 = 0
    let mut esc = false
    let mut delta = 0
    for k in 0..<s.length() {
      let cu = s.code_unit_at(k)
      if esc {
        esc = false
        continue
      }
      if in_q != 0 {
        if cu == '\\' {
          esc = true
        } else if cu == in_q {
          in_q = 0
        }
        continue
      }
      if cu == '"' || cu == '\'' {
        in_q = cu
        continue
      }
      if cu == '{' {
        delta += 1
      } else if cu == '}' {
        delta -= 1
      }
    }
    delta
  }

  fn process_statement(raw : String, start_off : Int32, end_off : Int32) {
    let trimmed = trim_s(raw)
    let span = @positions.span(source, start_off, end_off)
    if trimmed.is_empty() {
      return
    }
    if trimmed.has_prefix("%%{") && trimmed.has_suffix("}%%") {
      directives.push(trimmed)
      return
    }
    if trimmed.has_prefix("%%") {
      let body = trim_s(trimmed.exact_view(start=2).to_owned())
      statements.push({ kind: Comment(body), span, })
      return
    }
    if header == None {
      for kw in ["agentflow-beta", "agentflow"] {
        if trimmed == kw ||
          trimmed.has_prefix(kw + " ") ||
          trimmed.has_prefix(kw + "\t") {
          header = Some(kw)
          let tail = trim_s(trimmed.exact_view(start=kw.length()).to_owned())
          if !tail.is_empty() {
            direction = Some(tail)
          }
          return
        }
      }
      add_diag(
        "agentflow/header",
        "Expected agentflow or agentflow-beta header",
        Some(span),
      )
      return
    }
    if trimmed == "end" {
      if flow_depth == 0 {
        add_diag(
          "agentflow/unexpected-end",
          "Unexpected 'end' without matching 'flow'",
          Some(span),
        )
        statements.push({ kind: Invalid(trimmed), span, })
      } else {
        flow_depth -= 1
        flow_open_spans.pop() |> ignore
        statements.push({ kind: EndFlow, span, })
      }
      return
    }
    if trimmed.has_prefix("flow ") || trimmed.has_prefix("flow\t") {
      let rest = trim_s(trimmed.exact_view(start=4).to_owned())
      flow_depth += 1
      if flow_depth > limits.depth {
        add_diag(
          "agentflow/depth-limit",
          "Flow nesting depth limit exceeded",
          Some(span),
        )
        return
      }
      flow_open_spans.push(span)
      match parse_node_head(rest) {
        Some((id, label, _, meta)) =>
          statements.push({ kind: Flow(id~, label~, metadata=meta), span, })
        None => {
          add_diag("agentflow/syntax", "Invalid flow declaration", Some(span))
          statements.push({ kind: Invalid(trimmed), span, })
        }
      }
      return
    }
    if trimmed.has_prefix("connector ") || trimmed.has_prefix("connector\t") {
      let rest = trim_s(trimmed.exact_view(start=9).to_owned())
      match parse_node_head(rest) {
        Some((id, label, _, meta)) =>
          statements.push({ kind: Connector(id~, label~, metadata=meta), span, })
        None => {
          add_diag(
            "agentflow/syntax",
            "Invalid connector declaration",
            Some(span),
          )
          statements.push({ kind: Invalid(trimmed), span, })
        }
      }
      return
    }
    if trimmed.has_prefix("direction ") {
      let d = trim_s(trimmed.exact_view(start=10).to_owned())
      statements.push({ kind: Direction(d), span, })
      return
    }
    if trimmed.has_prefix("title ") {
      statements.push({
        kind: Title(trim_s(trimmed.exact_view(start=6).to_owned())),
        span,
      })
      return
    }
    if trimmed.has_prefix("accTitle:") {
      statements.push({
        kind: AccTitle(trim_s(trimmed.exact_view(start=9).to_owned())),
        span,
      })
      return
    }
    if trimmed.has_prefix("accDescr:") {
      statements.push({
        kind: AccDescription(trim_s(trimmed.exact_view(start=9).to_owned())),
        span,
      })
      return
    }
    if trimmed.has_prefix("classDef ") ||
      trimmed.has_prefix("class ") ||
      trimmed.has_prefix("style ") ||
      trimmed.has_prefix("linkStyle ") {
      statements.push({ kind: Presentation(trimmed), span, })
      return
    }
    // Check for edge or chained edges
    if find_edge_op(trimmed, 0) is Some(_) {
      let mut cursor = 0
      let mut prev_id : String? = None
      let mut pending_op : (@ast.EdgeOp, String?)? = None
      while cursor <= trimmed.length() {
        let next_op = find_edge_op(trimmed, cursor)
        let seg_end = match next_op {
          Some((op_s, _, _, _)) => op_s
          None => trimmed.length()
        }
        let seg = trim_s(
          trimmed.exact_view(start=cursor, end=seg_end).to_owned(),
        )
        match parse_node_head(seg) {
          Some((id, label, bk, meta)) => {
            if label != None || bk != None || !meta.is_empty() {
              statements.push({
                kind: Step(id~, label~, bracket_kind=bk, metadata=meta),
                span,
              })
            }
            if prev_id is Some(src) && pending_op is Some((op, elabel)) {
              statements.push({
                kind: Edge(source=src, target=id, label=elabel, op~),
                span,
              })
            }
            prev_id = Some(id)
          }
          None => {
            add_diag(
              "agentflow/syntax",
              "Invalid edge endpoint in agentflow",
              Some(span),
            )
            statements.push({ kind: Invalid(trimmed), span, })
            return
          }
        }
        match next_op {
          Some((_, op_e, op, elabel)) => {
            pending_op = Some((op, elabel))
            cursor = op_e
          }
          None => break
        }
      }
      return
    }
    // Single step declaration
    match parse_node_head(trimmed) {
      Some((id, label, bk, meta)) =>
        statements.push({
          kind: Step(id~, label~, bracket_kind=bk, metadata=meta),
          span,
        })
      None => {
        add_diag(
          "agentflow/syntax",
          "Unrecognized agentflow statement",
          Some(span),
        )
        statements.push({ kind: Invalid(trimmed), span, })
      }
    }
  }

  while pos < len {
    work += 1
    if work > limits.work {
      add_diag("agentflow/work-limit", "Parser work limit exceeded", None)
      break
    }
    let line_start = pos
    while pos < len && source.code_unit_at(pos) != '\n' {
      pos += 1
    }
    if pos < len && source.code_unit_at(pos) == '\n' {
      pos += 1
    }
    let line_text = source.exact_view(start=line_start, end=pos).to_owned()
    let trimmed = trim_s(line_text)
    if header == None && trimmed == "---" {
      if !in_front {
        in_front = true
        front_start = line_start
      } else {
        in_front = false
        let fm_text = source.exact_view(start=front_start, end=pos).to_owned()
        front_matter = Some(fm_text)
        tokens.push({ kind: FrontMatter, text: fm_text, offset: front_start, })
      }
      continue
    }
    if in_front {
      continue
    }
    if meta_braces > 0 {
      meta_acc = meta_acc + line_text
      meta_braces += brace_delta(line_text)
      tokens.push({ kind: Statement, text: line_text, offset: line_start, })
      if meta_braces <= 0 {
        meta_braces = 0
        process_statement(meta_acc, meta_start, pos)
        meta_acc = ""
      }
      continue
    }
    if trimmed.is_empty() {
      tokens.push({ kind: Whitespace, text: line_text, offset: line_start, })
      continue
    }
    if trimmed.has_prefix("%%{") && trimmed.has_suffix("}%%") {
      tokens.push({ kind: Directive, text: line_text, offset: line_start, })
      process_statement(line_text, line_start, pos)
      continue
    }
    if trimmed.has_prefix("%%") {
      tokens.push({ kind: Comment, text: line_text, offset: line_start, })
      process_statement(line_text, line_start, pos)
      continue
    }
    if trimmed.contains("@{") && brace_delta(trimmed) > 0 {
      meta_acc = line_text
      meta_start = line_start
      meta_braces = brace_delta(trimmed)
      tokens.push({ kind: Statement, text: line_text, offset: line_start, })
      continue
    }
    let kind : @cst.TokenKind = if header == None { Header } else { Statement }
    tokens.push({ kind, text: line_text, offset: line_start, })
    process_statement(line_text, line_start, pos)
  }
  if in_front {
    let rest = source.exact_view(start=front_start, end=len).to_owned()
    tokens.push({ kind: Error, text: rest, offset: front_start, })
    add_diag("agentflow/syntax", "Unterminated front matter block", None)
  }
  if !meta_acc.is_empty() {
    process_statement(meta_acc, meta_start, len)
  }
  for open_span in flow_open_spans {
    add_diag(
      "agentflow/unclosed-flow",
      "Unclosed 'flow' block (missing 'end')",
      Some(open_span),
    )
  }
  let tree = @cst.Node::new(tokens[:])
  let has_err = diagnostics.iter().any(d => d.severity == Error)
  let ast = match header {
    Some(h) if !has_err =>
      Some(
        @ast.Diagram::new(
          statements[:],
          header=h,
          direction?,
          front_matter?,
          directives=directives[:],
        ),
      )
    _ => None
  }
  { tree, ast, diagnostics: ReadOnlyArray::from_array(diagnostics), }
}
