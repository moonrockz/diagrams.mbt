///|
pub struct ParseCstResult {
  cst : @gitgraph_cst.Node
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub struct ParseAstResult {
  document : @gitgraph_ast.Document?
  cst : @gitgraph_cst.Node
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
fn is_ws(ch : UInt16) -> Bool {
  ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n'
}

///|
fn unquote(text : String) -> String {
  let trimmed = text.trim(chars=" \t\r\n").to_owned()
  if trimmed.length() >= 2 &&
    (
      (trimmed.has_prefix("\"") && trimmed.has_suffix("\"")) ||
      (trimmed.has_prefix("'") && trimmed.has_suffix("'"))
    ) {
    trimmed[1:trimmed.length() - 1].to_owned()
  } else {
    trimmed
  }
}

///|
fn split_lines_with_offsets(source : String) -> Array[(String, Int32, Int32)] {
  let out : Array[(String, Int32, Int32)] = []
  let len = source.length()
  let mut i = 0
  while i < len {
    let start = i
    while i < len && source[i] != '\n' {
      i += 1
    }
    let line_end = i
    if i < len && source[i] == '\n' {
      i += 1
    }
    out.push((source[start:i].to_owned(), start, line_end))
  }
  out
}

///|
fn split_line_and_ending(raw : String) -> (String, String) {
  let len = raw.length()
  if len >= 2 && raw[len - 2] == '\r' && raw[len - 1] == '\n' {
    (raw[0:len - 2].to_owned(), raw[len - 2:len].to_owned())
  } else if len >= 1 && (raw[len - 1] == '\n' || raw[len - 1] == '\r') {
    (raw[0:len - 1].to_owned(), raw[len - 1:len].to_owned())
  } else {
    (raw, "")
  }
}

///|
/// Tokenizes key: value pairs inside gitGraph command arguments while respecting quoted strings.
fn parse_kv_args(rest : String) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  let n = rest.length()
  let mut i = 0
  while i < n {
    while i < n && is_ws(rest[i]) {
      i += 1
    }
    if i >= n {
      break
    }
    let k_start = i
    while i < n && rest[i] != ':' && !is_ws(rest[i]) {
      i += 1
    }
    let key = rest[k_start:i].to_owned().to_lower()
    while i < n && is_ws(rest[i]) {
      i += 1
    }
    if i < n && rest[i] == ':' {
      i += 1
    } else {
      continue
    }
    while i < n && is_ws(rest[i]) {
      i += 1
    }
    if i >= n {
      break
    }
    let val = if rest[i] == '"' || rest[i] == '\'' {
      let q = rest[i]
      i += 1
      let v_start = i
      while i < n && rest[i] != q {
        i += 1
      }
      let s = rest[v_start:i].to_owned()
      if i < n {
        i += 1
      }
      s
    } else {
      let v_start = i
      while i < n && !is_ws(rest[i]) {
        i += 1
      }
      rest[v_start:i].to_owned()
    }
    out.push((key, val))
  }
  out
}

///|
fn parse_int(s : String) -> Int32? {
  let t = s.trim(chars=" \t\r\n").to_owned()
  if t.is_empty() {
    return None
  }
  let mut neg = false
  let mut i = 0
  if t[0] == '-' {
    neg = true
    i = 1
  }
  if i >= t.length() {
    return None
  }
  let mut acc = 0
  while i < t.length() {
    let ch = t[i].to_int()
    if ch < 48 || ch > 57 {
      return None
    }
    acc = acc * 10 + (ch - 48)
    i += 1
  }
  Some(if neg { -acc } else { acc })
}

///|
fn parse_header_orientation(trimmed : String) -> @gitgraph.Orientation? {
  let rest = trimmed[8:trimmed.length()]
    .to_owned()
    .trim(chars=" \t\r\n:")
    .to_owned()
  if rest.is_empty() {
    Some(LR)
  } else {
    @gitgraph.Orientation::parse(rest)
  }
}

///|
pub fn parse_cst(
  source : String,
  limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
) -> ParseCstResult {
  let tokens : Array[@gitgraph_cst.Token] = []
  let diags : Array[@diagrams.Diagnostic] = []
  if source.length() > limits.source {
    diags.push(
      @diagrams.Diagnostic::error(
        "mermaid/gitgraph/source-limit", "GitGraph source exceeds configured size limit",
      ),
    )
    tokens.push({ kind: Error, text: source, offset: 0, })
    return {
      cst: @gitgraph_cst.Node::new(tokens[:]),
      diagnostics: ReadOnlyArray::from_array(diags),
    }
  }
  let lines = split_lines_with_offsets(source)
  let mut idx = 0
  let mut seen_header = false
  if lines.length() > 0 {
    let (first_raw, first_off, _) = lines[0]
    let (first_body, _) = split_line_and_ending(first_raw)
    if first_body.trim(chars=" \t\r\n") == "---" {
      let mut end_idx = -1
      for j in 1..<lines.length() {
        let (b, _) = split_line_and_ending(lines[j].0)
        if b.trim(chars=" \t\r\n") == "---" {
          end_idx = j
          break
        }
      }
      if end_idx >= 0 {
        let fm = StringBuilder()
        for j in 0..<=end_idx {
          fm.write_string(lines[j].0)
        }
        tokens.push({
          kind: FrontMatter,
          text: fm.to_string(),
          offset: first_off,
        })
        idx = end_idx + 1
      }
    }
  }
  while idx < lines.length() {
    let (raw, off, _) = lines[idx]
    let (body, ending) = split_line_and_ending(raw)
    let mut lead = 0
    while lead < body.length() && is_ws(body[lead]) {
      lead += 1
    }
    if lead > 0 {
      tokens.push({
        kind: Whitespace,
        text: body[0:lead].to_owned(),
        offset: off,
      })
    }
    let content = body[lead:body.length()].to_owned()
    let trimmed = content.trim(chars=" \t\r\n").to_owned()
    if trimmed.is_empty() {
      if !content.is_empty() {
        tokens.push({ kind: Whitespace, text: content, offset: off + lead, })
      }
    } else if trimmed.has_prefix("%%{") {
      tokens.push({ kind: Directive, text: content, offset: off + lead, })
    } else if trimmed.has_prefix("%%") {
      tokens.push({ kind: Comment, text: content, offset: off + lead, })
    } else if !seen_header {
      if trimmed == "gitGraph" ||
        trimmed.has_prefix("gitGraph ") ||
        trimmed.has_prefix("gitGraph:") {
        seen_header = true
        tokens.push({ kind: Header, text: content, offset: off + lead, })
      } else {
        tokens.push({ kind: Error, text: content, offset: off + lead, })
        if diags.length() < limits.diagnostics {
          diags.push(
            @diagrams.Diagnostic::error(
              "mermaid/gitgraph/missing-header",
              "Expected 'gitGraph' header",
              span=@positions.span(source, off + lead, off + body.length()),
            ),
          )
        }
      }
    } else {
      tokens.push({ kind: Statement, text: content, offset: off + lead, })
    }
    if !ending.is_empty() {
      tokens.push({
        kind: Whitespace,
        text: ending,
        offset: off + body.length(),
      })
    }
    idx += 1
  }
  if !seen_header && diags.is_empty() {
    diags.push(
      @diagrams.Diagnostic::error(
        "mermaid/gitgraph/missing-header", "Missing 'gitGraph' header",
      ),
    )
  }
  {
    cst: @gitgraph_cst.Node::new(tokens[:]),
    diagnostics: ReadOnlyArray::from_array(diags),
  }
}

///|
/// Splits the first positional token (quoted or bare) from the remaining string.
fn split_first_arg(rest : String) -> (String, String) {
  let t = rest.trim(chars=" \t\r\n").to_owned()
  if t.is_empty() {
    return ("", "")
  }
  if t[0] == '"' || t[0] == '\'' {
    let q = t[0]
    let mut i = 1
    while i < t.length() && t[i] != q {
      i += 1
    }
    let first = t[1:i].to_owned()
    let after = if i + 1 < t.length() {
      t[i + 1:t.length()].to_owned().trim(chars=" \t\r\n").to_owned()
    } else {
      ""
    }
    (first, after)
  } else {
    let mut i = 0
    while i < t.length() && !is_ws(t[i]) {
      i += 1
    }
    let first = t[0:i].to_owned()
    let after = t[i:t.length()].to_owned().trim(chars=" \t\r\n").to_owned()
    (first, after)
  }
}

///|
pub fn parse_ast(
  source : String,
  limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
) -> ParseAstResult {
  let cst_res = parse_cst(source, limits~)
  let diags : Array[@diagrams.Diagnostic] = []
  for d in cst_res.diagnostics {
    diags.push(d)
  }
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(
        @diagrams.Diagnostic::error("mermaid/gitgraph/" + code, msg, span~),
      )
    }
  }
  let mut front_matter : String? = None
  let mut header : String? = None
  let mut header_span : @diagrams.Span? = None
  let mut orientation = @gitgraph.Orientation::LR
  let stmts : Array[@gitgraph_ast.Statement] = []
  let mut work = 0
  for tok in cst_res.cst.children {
    work += 1
    if work > limits.work {
      push_err(
        "work-limit",
        "GitGraph parse work limit exceeded",
        tok.span(source),
      )
      break
    }
    let span = tok.span(source)
    match tok.kind {
      FrontMatter => front_matter = Some(tok.text)
      Whitespace => ()
      Comment => stmts.push(Comment(tok.text, span))
      Directive => stmts.push(Directive(tok.text, span))
      Error => stmts.push(Error(tok.text, span))
      Header => {
        let h = tok.text.trim(chars=" \t\r\n").to_owned()
        header = Some(h)
        header_span = Some(span)
        match parse_header_orientation(h) {
          Some(o) => orientation = o
          None =>
            push_err(
              "invalid-orientation",
              "Unsupported gitGraph orientation in header: " + h,
              span,
            )
        }
      }
      Statement => {
        let trimmed = tok.text.trim(chars=" \t\r\n").to_owned()
        if trimmed.has_prefix("title ") {
          stmts.push(
            Title(
              trimmed[6:trimmed.length()]
              .to_owned()
              .trim(chars=" \t\r\n")
              .to_owned(),
              span,
            ),
          )
        } else if trimmed.has_prefix("accTitle:") {
          stmts.push(
            AccTitle(
              trimmed[9:trimmed.length()]
              .to_owned()
              .trim(chars=" \t\r\n")
              .to_owned(),
              span,
            ),
          )
        } else if trimmed.has_prefix("accDescr:") {
          stmts.push(
            AccDescr(
              trimmed[9:trimmed.length()]
              .to_owned()
              .trim(chars=" \t\r\n")
              .to_owned(),
              span,
            ),
          )
        } else if trimmed == "commit" || trimmed.has_prefix("commit ") {
          let rest = if trimmed.length() > 6 {
            trimmed[6:trimmed.length()].to_owned()
          } else {
            ""
          }
          let mut id : String? = None
          let mut ctype : @gitgraph.CommitType? = None
          let mut tag : String? = None
          for kv in parse_kv_args(rest) {
            match kv.0 {
              "id" => id = Some(kv.1)
              "tag" => tag = Some(kv.1)
              "type" =>
                match @gitgraph.CommitType::parse(kv.1) {
                  Some(ct) => ctype = Some(ct)
                  None =>
                    push_err(
                      "invalid-commit-type",
                      "Unsupported commit type: " + kv.1,
                      span,
                    )
                }
              _ => ()
            }
          }
          stmts.push(Commit(id, ctype, tag, span))
        } else if trimmed.has_prefix("branch ") {
          let rest = trimmed[7:trimmed.length()].to_owned()
          let (name, tail) = split_first_arg(rest)
          if name.is_empty() {
            push_err("invalid-branch", "Missing branch name", span)
            stmts.push(Error(trimmed, span))
          } else {
            let mut order : Int32? = None
            for kv in parse_kv_args(tail) {
              if kv.0 == "order" {
                match parse_int(kv.1) {
                  Some(v) => order = Some(v)
                  None =>
                    push_err(
                      "invalid-order",
                      "Branch order must be an integer: " + kv.1,
                      span,
                    )
                }
              }
            }
            stmts.push(Branch(name, order, span))
          }
        } else if trimmed.has_prefix("checkout ") {
          let name = unquote(trimmed[9:trimmed.length()].to_owned())
          if name.is_empty() {
            push_err(
              "invalid-checkout", "Missing branch name for checkout", span,
            )
            stmts.push(Error(trimmed, span))
          } else {
            stmts.push(Checkout(name, span))
          }
        } else if trimmed.has_prefix("switch ") {
          let name = unquote(trimmed[7:trimmed.length()].to_owned())
          if name.is_empty() {
            push_err("invalid-checkout", "Missing branch name for switch", span)
            stmts.push(Error(trimmed, span))
          } else {
            stmts.push(Checkout(name, span))
          }
        } else if trimmed.has_prefix("merge ") {
          let rest = trimmed[6:trimmed.length()].to_owned()
          let (name, tail) = split_first_arg(rest)
          if name.is_empty() {
            push_err("invalid-merge", "Missing branch name for merge", span)
            stmts.push(Error(trimmed, span))
          } else {
            let mut id : String? = None
            let mut ctype : @gitgraph.CommitType? = None
            let mut tag : String? = None
            for kv in parse_kv_args(tail) {
              match kv.0 {
                "id" => id = Some(kv.1)
                "tag" => tag = Some(kv.1)
                "type" =>
                  match @gitgraph.CommitType::parse(kv.1) {
                    Some(ct) => ctype = Some(ct)
                    None =>
                      push_err(
                        "invalid-commit-type",
                        "Unsupported merge commit type: " + kv.1,
                        span,
                      )
                  }
                _ => ()
              }
            }
            stmts.push(Merge(name, id, ctype, tag, span))
          }
        } else if trimmed.has_prefix("cherry-pick ") {
          let rest = trimmed[12:trimmed.length()].to_owned()
          let mut id : String? = None
          let mut parent : String? = None
          let mut tag : String? = None
          for kv in parse_kv_args(rest) {
            match kv.0 {
              "id" => id = Some(kv.1)
              "parent" => parent = Some(kv.1)
              "tag" => tag = Some(kv.1)
              _ => ()
            }
          }
          match id {
            Some(cid) => stmts.push(CherryPick(cid, parent, tag, span))
            None => {
              push_err(
                "invalid-cherry-pick", "cherry-pick requires id: \"...\"", span,
              )
              stmts.push(Error(trimmed, span))
            }
          }
        } else {
          push_err(
            "invalid-statement",
            "Unrecognized gitGraph statement: " + trimmed,
            span,
          )
          stmts.push(Error(trimmed, span))
        }
      }
    }
  }
  let document : @gitgraph_ast.Document? = match header {
    Some(h) =>
      Some(
        @gitgraph_ast.Document::new(
          stmts[:],
          header=h,
          orientation~,
          header_span?,
          front_matter?,
        ),
      )
    None => None
  }
  { document, cst: cst_res.cst, diagnostics: ReadOnlyArray::from_array(diags), }
}
