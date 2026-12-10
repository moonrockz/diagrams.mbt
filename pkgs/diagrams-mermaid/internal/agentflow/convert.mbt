///|
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "agentflow/work-limit", "agentflow/node-limit", "agentflow/edge-limit", "agentflow/direction",
  "agentflow/unapplied-presentation",
]

///|
#derive(Eq, Debug)
pub struct Conversion {
  agentflow : @model.AgentFlow?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub extend Conversion with Eq::{equal, not_equal}

///|
pub extend Conversion with @debug.Debug::{to_repr}

///|
fn meta_get(entries : ReadOnlyArray[@ast.MetaEntry], key : String) -> String? {
  for e in entries {
    if e.key == key {
      return Some(e.value)
    }
  }
  None
}

///|
fn meta_placement(
  target : String,
  entries : ReadOnlyArray[@ast.MetaEntry],
  diagnostics : Array[@diagrams.Diagnostic],
) -> @grid.CellPlacement? {
  let mut row : Int32? = None
  let mut col : Int32? = None
  let mut h : @grid.HorizontalAlign? = None
  let mut v : @grid.VerticalAlign? = None
  let mut found = false
  for e in entries {
    match e.key {
      "row" => {
        found = true
        let parsed = Some(@string.parse_int(e.value)) catch { _ => None }
        match parsed {
          Some(n) => row = Some(n)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-coordinate",
                "Invalid row '\{e.value}' for '\{target}'",
              ),
            )
        }
      }
      "column" | "col" => {
        found = true
        let parsed = Some(@string.parse_int(e.value)) catch { _ => None }
        match parsed {
          Some(n) => col = Some(n)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-coordinate",
                "Invalid column '\{e.value}' for '\{target}'",
              ),
            )
        }
      }
      "horizontalAlign" | "horizontal_align" | "hAlign" => {
        found = true
        match @grid.HorizontalAlign::parse(e.value) {
          Some(a) => h = Some(a)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-align",
                "Invalid horizontalAlign '\{e.value}' for '\{target}'",
              ),
            )
        }
      }
      "verticalAlign" | "vertical_align" | "vAlign" => {
        found = true
        match @grid.VerticalAlign::parse(e.value) {
          Some(a) => v = Some(a)
          None =>
            diagnostics.push(
              @diagrams.Diagnostic::error(
                "grid/invalid-align",
                "Invalid verticalAlign '\{e.value}' for '\{target}'",
              ),
            )
        }
      }
      _ => ()
    }
  }
  if !found {
    return None
  }
  let p = @grid.CellPlacement::new(
    row?,
    column?=col,
    horizontal_align?=h,
    vertical_align?=v,
  )
  for d in @grid.validate_placement(target, p) {
    diagnostics.push(d)
  }
  Some(p)
}

///|
pub fn to_agentflow(
  diagram : @ast.Diagram,
  limits~ : @limits.AgentFlowLimits = @limits.AgentFlowLimits::new(),
  id~ : String = "agentflow",
) -> Conversion {
  let diagnostics : Array[@diagrams.Diagnostic] = []
  let mut direction = match diagram.direction {
    Some(d) =>
      match @flowchart.direction(d) {
        Some(dir) => dir
        None => {
          diagnostics.push(
            @diagrams.Diagnostic::error(
              "agentflow/direction",
              "Unsupported agentflow direction: " + d,
            ),
          )
          TB
        }
      }
    None => TB
  }
  let mut title : String? = None
  let mut acc_title : String? = None
  let mut acc_descr : String? = None
  let mut grid_spec : @grid.GridSpec? = None
  if diagram.front_matter is Some(front) {
    let parsed_grid = @metadata.parse_front_matter_grid(
      front,
      depth_limit=limits.depth,
      work_limit=limits.work,
    )
    grid_spec = parsed_grid.spec
    for d in parsed_grid.diagnostics {
      diagnostics.push(d)
    }
    if parsed_grid.has_non_grid_config {
      diagnostics.push(
        @diagrams.Diagnostic::warning(
          "agentflow/unapplied-presentation", "Non-grid front matter remains source data",
        ),
      )
    }
  }
  if !diagram.directives.is_empty() {
    diagnostics.push(
      @diagrams.Diagnostic::warning(
        "agentflow/unapplied-presentation", "Mermaid directives remain source data",
      ),
    )
  }
  let flows : Array[@model.Flow] = []
  let flow_index : Map[String, Int32] = Map([])
  let steps : Array[@model.Step] = []
  let step_index : Map[String, Int32] = Map([])
  let connectors : Array[@model.Connector] = []
  let connector_index : Map[String, Int32] = Map([])
  let edges : Array[@model.Edge] = []
  let flow_stack : Array[String] = []
  let mut edge_counter = 0

  fn merge_p(
    target : String,
    inline_p : @grid.CellPlacement?,
  ) -> @grid.CellPlacement? {
    match (grid_spec.bind(s => s.placement(target)), inline_p) {
      (Some(a), Some(b)) => Some(a.merge(b))
      (None, Some(b)) => Some(b)
      (Some(a), None) => Some(a)
      (None, None) => None
    }
  }

  fn ensure_step(sid : String, span : @diagrams.Span, idx : Int32) {
    if flow_index.contains(sid) ||
      step_index.contains(sid) ||
      connector_index.contains(sid) {
      return
    }
    step_index[sid] = steps.length()
    steps.push(
      @model.Step::new(
        sid,
        flow?=flow_stack.last(),
        placement?=merge_p(sid, None),
        origin=@flowchart.SourceBinding::new(
          "mermaid",
          "statement/\{idx}/step/\{sid}",
          span~,
        ),
      ),
    )
  }

  for stmt_idx, stmt in diagram.statements {
    match stmt.kind {
      Flow(id=fid, label~, metadata~) => {
        let meta_pairs = metadata.map(m => (m.key, m.value))
        let p = merge_p(fid, meta_placement(fid, metadata, diagnostics))
        let f = @model.Flow::new(
          fid,
          label=label.unwrap_or(fid),
          parent?=flow_stack.last(),
          model?=meta_get(metadata, "model"),
          instruction?=meta_get(metadata, "instruction"),
          metadata=meta_pairs[:],
          placement?=p,
          origin=@flowchart.SourceBinding::new(
            "mermaid",
            "statement/\{stmt_idx}/flow/\{fid}",
            span=stmt.span,
          ),
        )
        if !flow_index.contains(fid) {
          flow_index[fid] = flows.length()
          flows.push(f)
        }
        flow_stack.push(fid)
      }
      EndFlow => flow_stack.pop() |> ignore
      Connector(id=cid, label~, metadata~) => {
        let meta_pairs = metadata.map(m => (m.key, m.value))
        let p = merge_p(cid, meta_placement(cid, metadata, diagnostics))
        let c = @model.Connector::new(
          cid,
          label=label.unwrap_or(cid),
          protocol?=meta_get(metadata, "protocol"),
          url?=meta_get(metadata, "url"),
          metadata=meta_pairs[:],
          placement?=p,
          origin=@flowchart.SourceBinding::new(
            "mermaid",
            "statement/\{stmt_idx}/connector/\{cid}",
            span=stmt.span,
          ),
        )
        match connector_index.get(cid) {
          Some(i) => connectors[i] = c
          None => {
            connector_index[cid] = connectors.length()
            connectors.push(c)
          }
        }
      }
      Step(id=sid, label~, bracket_kind~, metadata~) => {
        let meta_pairs = metadata.map(m => (m.key, m.value))
        let kind : @model.StepKind = match meta_get(metadata, "shape") {
          Some(s) => @model.StepKind::parse(s)
          None =>
            match bracket_kind {
              Some(bk) => @model.StepKind::parse(bk)
              None => Task
            }
        }
        let p = merge_p(sid, meta_placement(sid, metadata, diagnostics))
        let s = @model.Step::new(
          sid,
          label=label.unwrap_or(sid),
          kind~,
          flow?=flow_stack.last(),
          model?=meta_get(metadata, "model"),
          instruction?=meta_get(metadata, "instruction"),
          trigger?=meta_get(metadata, "trigger"),
          metadata=meta_pairs[:],
          placement?=p,
          origin=@flowchart.SourceBinding::new(
            "mermaid",
            "statement/\{stmt_idx}/step/\{sid}",
            span=stmt.span,
          ),
        )
        match step_index.get(sid) {
          Some(i) => steps[i] = s
          None => {
            step_index[sid] = steps.length()
            steps.push(s)
          }
        }
      }
      Edge(source~, target~, label~, op~) => {
        ensure_step(source, stmt.span, stmt_idx)
        ensure_step(target, stmt.span, stmt_idx)
        let eid = "edge_\{edge_counter}"
        edge_counter += 1
        let ekind : @model.EdgeKind = match op {
          ConnectorBinding => ConnectorBinding
          Sequence =>
            match label {
              Some(l) if !l.is_empty() => Branch
              _ => Sequence
            }
        }
        edges.push(
          @model.Edge::new(
            eid,
            source,
            target,
            label=label.unwrap_or(""),
            kind=ekind,
            origin=@flowchart.SourceBinding::new(
              "mermaid",
              "statement/\{stmt_idx}/edge/\{eid}",
              span=stmt.span,
            ),
          ),
        )
      }
      Direction(d) =>
        if @flowchart.direction(d) is Some(dir) {
          direction = dir
        }
      Title(t) => title = Some(t)
      AccTitle(t) => acc_title = Some(t)
      AccDescription(t) => acc_descr = Some(t)
      Presentation(_) =>
        diagnostics.push(
          @diagrams.Diagnostic::warning(
            "agentflow/unapplied-presentation", "Presentation styling remains source data",
          ),
        )
      Comment(_) | Invalid(_) => ()
    }
  }
  if diagnostics.iter().any(d => d.severity == Error) {
    return {
      agentflow: None,
      diagnostics: ReadOnlyArray::from_array(diagnostics),
    }
  }
  let model = @model.AgentFlow::new(
    id,
    steps[:],
    edges[:],
    flows=flows[:],
    connectors=connectors[:],
    direction~,
    title?,
    accessibility_title?=acc_title,
    accessibility_description?=acc_descr,
    grid?=grid_spec,
  )
  for
    d in @model.validate(
      model,
      nodes_limit=limits.nodes,
      edges_limit=limits.edges,
      depth_limit=limits.depth,
      work_limit=limits.work,
    ) {
    diagnostics.push(d)
  }
  {
    agentflow: if diagnostics.iter().any(d => d.severity == Error) {
      None
    } else {
      Some(model)
    },
    diagnostics: ReadOnlyArray::from_array(diagnostics),
  }
}
