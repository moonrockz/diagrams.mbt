///|
pub struct ParseCstResult {
  cst : @requirement_cst.Node
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub struct ParseAstResult {
  document : @requirement_ast.Document?
  cst : @requirement_cst.Node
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
fn parse_direction(token : String) -> @flowchart.Direction? {
  match token.trim(chars=" \t\r\n").to_upper().to_owned() {
    "TB" | "TD" => Some(TB)
    "BT" => Some(BT)
    "LR" => Some(LR)
    "RL" => Some(RL)
    _ => None
  }
}

///|
fn parse_name_and_placement(
  raw : String,
  diags : Array[@diagrams.Diagnostic],
  diag_limit : Int32,
) -> (String, @grid.CellPlacement?) {
  let mut text = raw.trim(chars=" \t\r\n").to_owned()
  let mut placement : @grid.CellPlacement? = None
  match text.find("@{") {
    Some(at_idx) => {
      let meta_part = text[at_idx:text.length()].to_owned()
      text = text[0:at_idx].to_owned().trim(chars=" \t\r\n").to_owned()
      let (p, p_diags) = @metadata.parse_inline_grid_placement(text, meta_part)
      placement = p
      for d in p_diags {
        if diags.length() < diag_limit {
          diags.push(d)
        }
      }
    }
    None => ()
  }
  (unquote(text), placement)
}

///|
fn is_req_keyword(word : String) -> Bool {
  match word.to_lower() {
    "requirement"
    | "functionalrequirement"
    | "interfacerequirement"
    | "performancerequirement"
    | "physicalrequirement"
    | "designconstraint" => true
    _ => false
  }
}

///|
/// Parses `source - rel -> target` or `target <- rel - source`.
fn parse_relationship_line(
  line : String,
) -> (String, String, @requirement.RelationshipKind)? {
  // Forward form: `<src> - <rel> -> <dst>`
  match line.find("->") {
    Some(arrow_idx) => {
      let lhs = line[0:arrow_idx].to_owned().trim(chars=" \t\r\n").to_owned()
      let rhs = line[arrow_idx + 2:line.length()]
        .to_owned()
        .trim(chars=" \t\r\n")
        .to_owned()
      match lhs.rev_find("-") {
        Some(dash_idx) => {
          let src = unquote(lhs[0:dash_idx].to_owned())
          let rel_name = lhs[dash_idx + 1:lhs.length()]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let dst = unquote(rhs)
          if !src.is_empty() && !dst.is_empty() && !rel_name.is_empty() {
            return Some(
              (src, dst, @requirement.RelationshipKind::parse(rel_name)),
            )
          }
        }
        None => ()
      }
    }
    None => ()
  }
  // Reverse form: `<dst> <- <rel> - <src>`
  match line.find("<-") {
    Some(arrow_idx) => {
      let dst = unquote(line[0:arrow_idx].to_owned())
      let rhs = line[arrow_idx + 2:line.length()]
        .to_owned()
        .trim(chars=" \t\r\n")
        .to_owned()
      match rhs.find("-") {
        Some(dash_idx) => {
          let rel_name = rhs[0:dash_idx]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let src = unquote(rhs[dash_idx + 1:rhs.length()].to_owned())
          if !src.is_empty() && !dst.is_empty() && !rel_name.is_empty() {
            return Some(
              (src, dst, @requirement.RelationshipKind::parse(rel_name)),
            )
          }
        }
        None => ()
      }
    }
    None => ()
  }
  None
}

///|
pub fn parse_cst(
  source : String,
  limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
) -> ParseCstResult {
  let tokens : Array[@requirement_cst.Token] = []
  let diags : Array[@diagrams.Diagnostic] = []
  if source.length() > limits.source {
    diags.push(
      @diagrams.Diagnostic::error(
        "mermaid/requirement/source-limit", "Requirement source exceeds configured size limit",
      ),
    )
    tokens.push({ kind: Error, text: source, offset: 0, })
    return {
      cst: @requirement_cst.Node::new(tokens[:]),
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
      if trimmed == "requirementDiagram" ||
        trimmed.has_prefix("requirementDiagram ") {
        seen_header = true
        tokens.push({ kind: Header, text: content, offset: off + lead, })
      } else {
        tokens.push({ kind: Error, text: content, offset: off + lead, })
        if diags.length() < limits.diagnostics {
          diags.push(
            @diagrams.Diagnostic::error(
              "mermaid/requirement/missing-header",
              "Expected 'requirementDiagram' header",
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
        "mermaid/requirement/missing-header", "Missing 'requirementDiagram' header",
      ),
    )
  }
  {
    cst: @requirement_cst.Node::new(tokens[:]),
    diagnostics: ReadOnlyArray::from_array(diags),
  }
}

///|
priv enum BlockMode {
  None
  ReqBlock
  ElemBlock
}

///|
pub fn parse_ast(
  source : String,
  limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
) -> ParseAstResult {
  let cst_res = parse_cst(source, limits~)
  let diags : Array[@diagrams.Diagnostic] = []
  for d in cst_res.diagnostics {
    diags.push(d)
  }
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(
        @diagrams.Diagnostic::error("mermaid/requirement/" + code, msg, span~),
      )
    }
  }
  let mut front_matter : String? = None
  let mut header : String? = None
  let mut header_span = @positions.span(source, 0, 0)
  let stmts : Array[@requirement_ast.Statement] = []
  let mut mode : BlockMode = None
  let mut cur_name = ""
  let mut cur_req_kind = @requirement.RequirementKind::Requirement
  let mut cur_req_id : String? = None
  let mut cur_text : String? = None
  let mut cur_risk : @requirement.RiskLevel? = None
  let mut cur_verify : @requirement.VerifyMethod? = None
  let mut cur_elem_type : String? = None
  let mut cur_doc_ref : String? = None
  let mut cur_placement : @grid.CellPlacement? = None
  let mut cur_span = @positions.span(source, 0, 0)
  let mut work = 0
  for tok in cst_res.cst.children {
    work += 1
    if work > limits.work {
      push_err(
        "work-limit",
        "Requirement parse work limit exceeded",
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
        header = Some(tok.text.trim(chars=" \t\r\n").to_owned())
        header_span = span
      }
      Statement => {
        let trimmed = tok.text.trim(chars=" \t\r\n").to_owned()
        match mode {
          ReqBlock => {
            if trimmed == "}" {
              stmts.push(
                RequirementDecl(
                  cur_req_kind, cur_name, cur_req_id, cur_text, cur_risk, cur_verify,
                  cur_placement, cur_span,
                ),
              )
              mode = None
            } else {
              match trimmed.find(":") {
                Some(colon) => {
                  let k = trimmed[0:colon]
                    .to_owned()
                    .trim(chars=" \t\r\n")
                    .to_lower()
                    .to_owned()
                  let v = unquote(
                    trimmed[colon + 1:trimmed.length()].to_owned(),
                  )
                  match k {
                    "id" => cur_req_id = Some(v)
                    "text" => cur_text = Some(v)
                    "risk" => cur_risk = Some(@requirement.RiskLevel::parse(v))
                    "verifymethod" | "verify_method" =>
                      cur_verify = Some(@requirement.VerifyMethod::parse(v))
                    _ => ()
                  }
                }
                None => {
                  push_err(
                    "invalid-field",
                    "Expected 'key: value' inside requirement block: " + trimmed,
                    span,
                  )
                  stmts.push(Error(trimmed, span))
                }
              }
            }
            continue
          }
          ElemBlock => {
            if trimmed == "}" {
              stmts.push(
                ElementDecl(
                  cur_name, cur_elem_type, cur_doc_ref, cur_placement, cur_span,
                ),
              )
              mode = None
            } else {
              match trimmed.find(":") {
                Some(colon) => {
                  let k = trimmed[0:colon]
                    .to_owned()
                    .trim(chars=" \t\r\n")
                    .to_lower()
                    .to_owned()
                  let v = unquote(
                    trimmed[colon + 1:trimmed.length()].to_owned(),
                  )
                  match k {
                    "type" => cur_elem_type = Some(v)
                    "docref" | "doc_ref" => cur_doc_ref = Some(v)
                    _ => ()
                  }
                }
                None => {
                  push_err(
                    "invalid-field",
                    "Expected 'key: value' inside element block: " + trimmed,
                    span,
                  )
                  stmts.push(Error(trimmed, span))
                }
              }
            }
            continue
          }
          None => ()
        }
        if trimmed.has_prefix("direction ") {
          let dir_str = trimmed[10:trimmed.length()].to_owned()
          match parse_direction(dir_str) {
            Some(d) => stmts.push(Direction(d, span))
            None => {
              push_err(
                "invalid-direction",
                "Unsupported Requirement direction: " + dir_str,
                span,
              )
              stmts.push(Error(trimmed, span))
            }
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
        } else if parse_relationship_line(trimmed) is Some((src, dst, rkind)) {
          stmts.push(RelationshipDecl(src, dst, rkind, span))
        } else if trimmed.has_suffix("{") {
          let head = trimmed[0:trimmed.length() - 1]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          match head.find(" ") {
            Some(sp) => {
              let kw = head[0:sp].to_owned().trim(chars=" \t\r\n").to_owned()
              let rest = head[sp + 1:head.length()].to_owned()
              let (name, placement) = parse_name_and_placement(
                rest,
                diags,
                limits.diagnostics,
              )
              if name.is_empty() {
                push_err(
                  "invalid-block",
                  "Missing block name: " + trimmed,
                  span,
                )
                stmts.push(Error(trimmed, span))
              } else if kw.to_lower() == "element" {
                mode = ElemBlock
                cur_name = name
                cur_elem_type = None
                cur_doc_ref = None
                cur_placement = placement
                cur_span = span
              } else if is_req_keyword(kw) {
                mode = ReqBlock
                cur_req_kind = @requirement.RequirementKind::parse(kw)
                cur_name = name
                cur_req_id = None
                cur_text = None
                cur_risk = None
                cur_verify = None
                cur_placement = placement
                cur_span = span
              } else {
                push_err(
                  "unknown-block",
                  "Unknown requirement block keyword: " + kw,
                  span,
                )
                stmts.push(Error(trimmed, span))
              }
            }
            None => {
              push_err(
                "invalid-block",
                "Invalid block header: " + trimmed,
                span,
              )
              stmts.push(Error(trimmed, span))
            }
          }
        } else {
          push_err(
            "invalid-statement",
            "Unrecognized requirement statement: " + trimmed,
            span,
          )
          stmts.push(Error(trimmed, span))
        }
      }
    }
  }
  match mode {
    ReqBlock => {
      push_err(
        "unclosed-block",
        "Unclosed requirement block '\{cur_name}'",
        cur_span,
      )
      stmts.push(
        RequirementDecl(
          cur_req_kind, cur_name, cur_req_id, cur_text, cur_risk, cur_verify, cur_placement,
          cur_span,
        ),
      )
    }
    ElemBlock => {
      push_err(
        "unclosed-block",
        "Unclosed element block '\{cur_name}'",
        cur_span,
      )
      stmts.push(
        ElementDecl(
          cur_name, cur_elem_type, cur_doc_ref, cur_placement, cur_span,
        ),
      )
    }
    None => ()
  }
  let document : @requirement_ast.Document? = match header {
    Some(h) =>
      Some(
        @requirement_ast.Document::new(
          stmts[:],
          header=h,
          header_span~,
          front_matter?,
        ),
      )
    None => None
  }
  { document, cst: cst_res.cst, diagnostics: ReadOnlyArray::from_array(diags), }
}
