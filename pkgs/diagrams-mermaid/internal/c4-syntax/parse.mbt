///|
pub struct ParseCstResult {
  cst : @c4_cst.Node
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub struct ParseAstResult {
  document : @c4_ast.Document?
  cst : @c4_cst.Node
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
fn parse_c4_header(trimmed : String) -> @c4.C4Kind? {
  let word = match trimmed.find(" ") {
    Some(sp) => trimmed[0:sp].to_owned()
    None => trimmed
  }
  @c4.C4Kind::parse(word)
}

///|
/// Splits comma-separated macro arguments respecting quotes, parsing `$key="val"` named args.
fn parse_macro_args(inner : String) -> ReadOnlyArray[@c4_ast.MacroArg] {
  let parts : Array[String] = []
  let cur = StringBuilder()
  let mut in_quote = false
  let mut quote_ch : UInt16 = '"'
  let mut i = 0
  while i < inner.length() {
    let ch = inner[i]
    if in_quote {
      if ch == quote_ch {
        in_quote = false
      }
      cur.write_char(ch.to_int().unsafe_to_char())
    } else if ch == '"' || ch == '\'' {
      in_quote = true
      quote_ch = ch
      cur.write_char(ch.to_int().unsafe_to_char())
    } else if ch == ',' {
      parts.push(cur.to_string().trim(chars=" \t\r\n").to_owned())
      cur.reset()
    } else {
      cur.write_char(ch.to_int().unsafe_to_char())
    }
    i += 1
  }
  let tail = cur.to_string().trim(chars=" \t\r\n").to_owned()
  if !tail.is_empty() || !parts.is_empty() {
    if !tail.is_empty() {
      parts.push(tail)
    }
  }
  let out : Array[@c4_ast.MacroArg] = []
  for part in parts {
    if part.has_prefix("$") {
      match part.find("=") {
        Some(eq_idx) => {
          let k = part[1:eq_idx].to_owned().trim(chars=" \t\r\n").to_owned()
          let v = unquote(part[eq_idx + 1:part.length()].to_owned())
          out.push({ name: Some(k), value: v, })
        }
        None => out.push({ name: None, value: unquote(part), })
      }
    } else {
      out.push({ name: None, value: unquote(part), })
    }
  }
  ReadOnlyArray::from_array(out)
}

///|
/// Parses `MacroName(args...)` optionally followed by `{`.
fn parse_macro_line(
  trimmed : String,
) -> (String, ReadOnlyArray[@c4_ast.MacroArg], Bool)? {
  let opens_block = trimmed.has_suffix("{")
  let core = if opens_block {
    trimmed[0:trimmed.length() - 1].to_owned().trim(chars=" \t\r\n").to_owned()
  } else {
    trimmed
  }
  guard core.find("(") is Some(lp) && core.has_suffix(")") && lp > 0 else {
    return None
  }
  let name = core[0:lp].to_owned().trim(chars=" \t\r\n").to_owned()
  let inner = core[lp + 1:core.length() - 1].to_owned()
  Some((name, parse_macro_args(inner), opens_block))
}

///|
pub fn parse_cst(
  source : String,
  limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> ParseCstResult {
  let tokens : Array[@c4_cst.Token] = []
  let diags : Array[@diagrams.Diagnostic] = []
  if source.length() > limits.source {
    diags.push(
      @diagrams.Diagnostic::error(
        "mermaid/c4/source-limit", "C4 source exceeds configured size limit",
      ),
    )
    tokens.push({ kind: Error, text: source, offset: 0, })
    return {
      cst: @c4_cst.Node::new(tokens[:]),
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
      if parse_c4_header(trimmed) is Some(_) {
        seen_header = true
        tokens.push({ kind: Header, text: content, offset: off + lead, })
      } else {
        tokens.push({ kind: Error, text: content, offset: off + lead, })
        if diags.length() < limits.diagnostics {
          diags.push(
            @diagrams.Diagnostic::error(
              "mermaid/c4/missing-header",
              "Expected C4Context, C4Container, C4Component, C4Dynamic or C4Deployment header",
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
        "mermaid/c4/missing-header", "Missing C4 header",
      ),
    )
  }
  {
    cst: @c4_cst.Node::new(tokens[:]),
    diagnostics: ReadOnlyArray::from_array(diags),
  }
}

///|
pub fn parse_ast(
  source : String,
  limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> ParseAstResult {
  let cst_res = parse_cst(source, limits~)
  let diags : Array[@diagrams.Diagnostic] = []
  for d in cst_res.diagnostics {
    diags.push(d)
  }
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(@diagrams.Diagnostic::error("mermaid/c4/" + code, msg, span~))
    }
  }
  let mut front_matter : String? = None
  let mut header : String? = None
  let mut header_span : @diagrams.Span? = None
  let mut kind = @c4.C4Kind::Context
  let stmts : Array[@c4_ast.Statement] = []
  let mut depth = 0
  let mut work = 0
  for tok in cst_res.cst.children {
    work += 1
    if work > limits.work {
      push_err("work-limit", "C4 parse work limit exceeded", tok.span(source))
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
        if parse_c4_header(h) is Some(k) {
          kind = k
        }
      }
      Statement => {
        let trimmed = tok.text.trim(chars=" \t\r\n").to_owned()
        if trimmed == "}" {
          if depth <= 0 {
            push_err(
              "unmatched-brace", "Unexpected '}' without open boundary", span,
            )
            stmts.push(Error(trimmed, span))
          } else {
            depth -= 1
            stmts.push(BoundaryClose(span))
          }
        } else if trimmed.has_prefix("title ") {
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
        } else if parse_macro_line(trimmed) is Some((name, args, opens)) {
          if opens {
            depth += 1
            if depth > limits.depth {
              push_err(
                "depth-limit", "C4 boundary nesting depth exceeded", span,
              )
            }
            stmts.push(BoundaryOpen(name, args, span))
          } else {
            stmts.push(MacroCall(name, args, span))
          }
        } else {
          push_err(
            "invalid-statement",
            "Unrecognized C4 statement: " + trimmed,
            span,
          )
          stmts.push(Error(trimmed, span))
        }
      }
    }
  }
  if depth > 0 {
    push_err(
      "unclosed-boundary",
      "Unclosed C4 boundary block",
      header_span.unwrap_or(@positions.span(source, 0, 0)),
    )
  }
  let document : @c4_ast.Document? = match header {
    Some(h) =>
      Some(
        @c4_ast.Document::new(
          stmts[:],
          header=h,
          kind~,
          header_span?,
          front_matter?,
        ),
      )
    None => None
  }
  { document, cst: cst_res.cst, diagnostics: ReadOnlyArray::from_array(diags), }
}
