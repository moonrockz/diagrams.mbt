///|
pub struct ParseCstResult {
  cst : @er_cst.Node
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub struct ParseAstResult {
  document : @er_ast.Document?
  cst : @er_cst.Node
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
fn parse_left_card(tok : String) -> @er.Cardinality? {
  match tok {
    "|o" | "o|" => Some(ZeroOrOne)
    "||" => Some(ExactlyOne)
    "}o" | "o{" => Some(ZeroOrMore)
    "}|" | "|{" => Some(OneOrMore)
    _ => None
  }
}

///|
fn parse_right_card(tok : String) -> @er.Cardinality? {
  match tok {
    "o|" | "|o" => Some(ZeroOrOne)
    "||" => Some(ExactlyOne)
    "o{" | "}o" => Some(ZeroOrMore)
    "|{" | "}|" => Some(OneOrMore)
    _ => None
  }
}

///|
/// Scans a line for a Mermaid ER relationship operator:
/// `<left_card>(--|..)<right_card>` outside quotes.
fn find_rel_operator(
  line : String,
) -> (Int32, Int32, @er.Cardinality, Bool, @er.Cardinality)? {
  let n = line.length()
  let mut in_quote = false
  let mut i = 0
  while i + 6 <= n {
    let ch = line[i]
    if ch == '"' {
      in_quote = !in_quote
      i += 1
      continue
    }
    if !in_quote {
      let left_s = line[i:i + 2].to_owned()
      let mid_s = line[i + 2:i + 4].to_owned()
      let right_s = line[i + 4:i + 6].to_owned()
      let identifying_opt : Bool? = if mid_s == "--" {
        Some(true)
      } else if mid_s == ".." {
        Some(false)
      } else {
        None
      }
      match
        (parse_left_card(left_s), identifying_opt, parse_right_card(right_s)) {
        (Some(lc), Some(ident), Some(rc)) =>
          return Some((i, i + 6, lc, ident, rc))
        _ => ()
      }
    }
    i += 1
  }
  None
}

///|
/// Parses an entity header spec such as `CUSTOMER`, `"Shop Customer"`,
/// `p["Person"]`, or `CUSTOMER@{ row: 1, column: 2 }`.
fn parse_entity_head(
  raw : String,
  diags : Array[@diagrams.Diagnostic],
  diag_limit : Int32,
) -> (String, String?, @grid.CellPlacement?) {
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
  // Check alias syntax: ID["Display Name"]
  match text.find("[") {
    Some(lb) if text.has_suffix("]") && lb > 0 => {
      let id = unquote(text[0:lb].to_owned())
      let alias_str = unquote(text[lb + 1:text.length() - 1].to_owned())
      (id, if alias_str.is_empty() { None } else { Some(alias_str) }, placement)
    }
    _ => (unquote(text), None, placement)
  }
}

///|
/// Parses a single attribute line inside an entity block:
/// `<type> <name> [PK[,FK|UK]*] ["comment"]`
fn parse_attribute_line(
  trimmed : String,
  span : @diagrams.Span,
) -> @er_ast.AttributeDecl? {
  // Extract optional trailing quoted comment
  let mut body = trimmed
  let mut comment : String? = None
  match body.find("\"") {
    Some(q1) => {
      let rest = body[q1 + 1:body.length()].to_owned()
      match rest.find("\"") {
        Some(q2) => {
          comment = Some(rest[0:q2].to_owned())
          body = body[0:q1].to_owned().trim(chars=" \t\r\n").to_owned()
        }
        None => ()
      }
    }
    None => ()
  }
  let parts : Array[String] = []
  for seg in body.split(" ") {
    let s = seg.to_owned().trim(chars=" \t\r\n").to_owned()
    if !s.is_empty() {
      parts.push(s)
    }
  }
  if parts.length() < 2 {
    return None
  }
  let type_name = parts[0]
  let name = parts[1]
  let keys : Array[@er.KeyKind] = []
  for idx in 2..<parts.length() {
    for k in parts[idx].split(",") {
      let ks = k.to_owned().trim(chars=" \t\r\n").to_owned()
      if !ks.is_empty() {
        keys.push(@er.KeyKind::parse(ks))
      }
    }
  }
  Some({
    type_name,
    name,
    keys: ReadOnlyArray::from_array(keys),
    comment,
    span,
  })
}

///|
pub fn parse_cst(
  source : String,
  limits~ : @limits.ErLimits = @limits.ErLimits::new(),
) -> ParseCstResult {
  let tokens : Array[@er_cst.Token] = []
  let diags : Array[@diagrams.Diagnostic] = []
  if source.length() > limits.source {
    diags.push(
      @diagrams.Diagnostic::error(
        "mermaid/er/source-limit", "ER source exceeds configured size limit",
      ),
    )
    tokens.push({ kind: Error, text: source, offset: 0, })
    return {
      cst: @er_cst.Node::new(tokens[:]),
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
      if trimmed == "erDiagram" || trimmed.has_prefix("erDiagram ") {
        seen_header = true
        tokens.push({ kind: Header, text: content, offset: off + lead, })
      } else {
        tokens.push({ kind: Error, text: content, offset: off + lead, })
        if diags.length() < limits.diagnostics {
          diags.push(
            @diagrams.Diagnostic::error(
              "mermaid/er/missing-header",
              "Expected 'erDiagram' header",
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
        "mermaid/er/missing-header", "Missing 'erDiagram' header",
      ),
    )
  }
  {
    cst: @er_cst.Node::new(tokens[:]),
    diagnostics: ReadOnlyArray::from_array(diags),
  }
}

///|
pub fn parse_ast(
  source : String,
  limits~ : @limits.ErLimits = @limits.ErLimits::new(),
) -> ParseAstResult {
  let cst_res = parse_cst(source, limits~)
  let diags : Array[@diagrams.Diagnostic] = []
  for d in cst_res.diagnostics {
    diags.push(d)
  }
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(@diagrams.Diagnostic::error("mermaid/er/" + code, msg, span~))
    }
  }
  let mut front_matter : String? = None
  let mut header : String? = None
  let mut header_span = @positions.span(source, 0, 0)
  let stmts : Array[@er_ast.Statement] = []
  let mut in_entity = false
  let mut cur_id = ""
  let mut cur_alias : String? = None
  let mut cur_placement : @grid.CellPlacement? = None
  let mut cur_span = @positions.span(source, 0, 0)
  let cur_attrs : Array[@er_ast.AttributeDecl] = []
  let mut work = 0
  for tok in cst_res.cst.children {
    work += 1
    if work > limits.work {
      push_err("work-limit", "ER parse work limit exceeded", tok.span(source))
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
        if in_entity {
          if trimmed == "}" {
            stmts.push(
              EntityDecl(
                cur_id,
                cur_alias,
                ReadOnlyArray::from_array(cur_attrs),
                cur_placement,
                cur_span,
              ),
            )
            cur_attrs.clear()
            in_entity = false
          } else {
            match parse_attribute_line(trimmed, span) {
              Some(attr) => cur_attrs.push(attr)
              None => {
                push_err(
                  "invalid-attribute",
                  "Invalid ER attribute declaration: " + trimmed,
                  span,
                )
                stmts.push(Error(trimmed, span))
              }
            }
          }
          continue
        }
        if trimmed.has_prefix("direction ") {
          let dir_str = trimmed[10:trimmed.length()].to_owned()
          match parse_direction(dir_str) {
            Some(d) => stmts.push(Direction(d, span))
            None => {
              push_err(
                "invalid-direction",
                "Unsupported ER direction: " + dir_str,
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
        } else if find_rel_operator(trimmed)
          is Some((op_start, op_end, lc, ident, rc)) {
          let left_raw = trimmed[0:op_start]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let right_and_label = trimmed[op_end:trimmed.length()]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let (right_raw, label) = match right_and_label.find(":") {
            Some(c_idx) =>
              (
                right_and_label[0:c_idx]
                .to_owned()
                .trim(chars=" \t\r\n")
                .to_owned(),
                unquote(
                  right_and_label[c_idx + 1:right_and_label.length()].to_owned(),
                ),
              )
            None => (right_and_label, "")
          }
          let left_id = unquote(left_raw)
          let right_id = unquote(right_raw)
          if left_id.is_empty() || right_id.is_empty() {
            push_err(
              "invalid-relationship", "ER relationship requires left and right entities",
              span,
            )
            stmts.push(Error(trimmed, span))
          } else {
            stmts.push(
              RelationshipDecl(left_id, lc, ident, rc, right_id, label, span),
            )
          }
        } else if trimmed.has_suffix("{") {
          let head_raw = trimmed[0:trimmed.length() - 1]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let (eid, alias_opt, placement) = parse_entity_head(
            head_raw,
            diags,
            limits.diagnostics,
          )
          if eid.is_empty() {
            push_err("invalid-entity", "Missing entity name before '{'", span)
            stmts.push(Error(trimmed, span))
          } else {
            in_entity = true
            cur_id = eid
            cur_alias = alias_opt
            cur_placement = placement
            cur_span = span
            cur_attrs.clear()
          }
        } else if trimmed.has_suffix("{}") {
          let head_raw = trimmed[0:trimmed.length() - 2]
            .to_owned()
            .trim(chars=" \t\r\n")
            .to_owned()
          let (eid, alias_opt, placement) = parse_entity_head(
            head_raw,
            diags,
            limits.diagnostics,
          )
          if eid.is_empty() {
            push_err("invalid-entity", "Missing entity name", span)
            stmts.push(Error(trimmed, span))
          } else {
            stmts.push(EntityDecl(eid, alias_opt, [], placement, span))
          }
        } else {
          // Standalone entity declaration (optionally with alias or @{ row, column })
          let (eid, alias_opt, placement) = parse_entity_head(
            trimmed,
            diags,
            limits.diagnostics,
          )
          if eid.is_empty() {
            push_err(
              "invalid-statement",
              "Unrecognized ER line: " + trimmed,
              span,
            )
            stmts.push(Error(trimmed, span))
          } else {
            stmts.push(EntityDecl(eid, alias_opt, [], placement, span))
          }
        }
      }
    }
  }
  if in_entity {
    push_err(
      "unclosed-entity",
      "Unclosed entity block for '\{cur_id}'",
      cur_span,
    )
    stmts.push(
      EntityDecl(
        cur_id,
        cur_alias,
        ReadOnlyArray::from_array(cur_attrs),
        cur_placement,
        cur_span,
      ),
    )
  }
  let document : @er_ast.Document? = match header {
    Some(h) =>
      Some(
        @er_ast.Document::new(stmts[:], header=h, header_span~, front_matter?),
      )
    None => None
  }
  { document, cst: cst_res.cst, diagnostics: ReadOnlyArray::from_array(diags), }
}
