///|
pub struct ConvertResult {
  diagram : @c4_model.C4Diagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
fn get_arg(
  args : ReadOnlyArray[@c4_ast.MacroArg],
  pos : Int32,
  names : ArrayView[String],
) -> String? {
  for arg in args {
    if arg.name is Some(k) {
      let kl = k.to_lower()
      for candidate in names {
        if kl == candidate {
          return Some(arg.value)
        }
      }
    }
  }
  let mut idx = 0
  for arg in args {
    if arg.name is None {
      if idx == pos {
        return Some(arg.value)
      }
      idx += 1
    }
  }
  None
}

///|
fn parse_int(s : String) -> Int32? {
  let t = s.trim(chars=" \t\r\n").to_owned()
  if t.is_empty() {
    return None
  }
  let mut acc = 0
  for i in 0..<t.length() {
    let ch = t[i].to_int()
    if ch < 48 || ch > 57 {
      return None
    }
    acc = acc * 10 + (ch - 48)
  }
  Some(acc)
}

///|
fn classify_boundary(name : String) -> @c4_model.BoundaryKind {
  match name {
    "Enterprise_Boundary" => Enterprise
    "System_Boundary" => System
    "Container_Boundary" => Container
    "Deployment_Node"
    | "Deployment_Node_L"
    | "Deployment_Node_R"
    | "Node"
    | "Node_L"
    | "Node_R" => DeploymentNode
    _ => Boundary
  }
}

///|
/// Returns `(ElementKind, external, has_tech_slot)` for known C4 element macros.
fn classify_element(name : String) -> (@c4_model.ElementKind, Bool, Bool)? {
  match name {
    "Person" => Some((Person, false, false))
    "Person_Ext" => Some((Person, true, false))
    "System" => Some((System, false, false))
    "System_Ext" => Some((System, true, false))
    "SystemDb" => Some((SystemDb, false, false))
    "SystemDb_Ext" => Some((SystemDb, true, false))
    "SystemQueue" => Some((SystemQueue, false, false))
    "SystemQueue_Ext" => Some((SystemQueue, true, false))
    "Container" => Some((Container, false, true))
    "Container_Ext" => Some((Container, true, true))
    "ContainerDb" => Some((ContainerDb, false, true))
    "ContainerDb_Ext" => Some((ContainerDb, true, true))
    "ContainerQueue" => Some((ContainerQueue, false, true))
    "ContainerQueue_Ext" => Some((ContainerQueue, true, true))
    "Component" => Some((Component, false, true))
    "Component_Ext" => Some((Component, true, true))
    "ComponentDb" => Some((ComponentDb, false, true))
    "ComponentDb_Ext" => Some((ComponentDb, true, true))
    "ComponentQueue" => Some((ComponentQueue, false, true))
    "ComponentQueue_Ext" => Some((ComponentQueue, true, true))
    "Deployment_Node"
    | "Deployment_Node_L"
    | "Deployment_Node_R"
    | "Node"
    | "Node_L"
    | "Node_R" => Some((DeploymentNode, false, true))
    _ => None
  }
}

///|
/// Returns `(RelationshipKind, DirectionHint, is_indexed)` for known C4 relationship macros.
fn classify_rel(
  name : String,
) -> (@c4_model.RelationshipKind, @c4_model.DirectionHint, Bool)? {
  match name {
    "Rel" => Some((Rel, Auto, false))
    "Rel_U" | "Rel_Up" => Some((Rel, Up, false))
    "Rel_D" | "Rel_Down" => Some((Rel, Down, false))
    "Rel_L" | "Rel_Left" => Some((Rel, Left, false))
    "Rel_R" | "Rel_Right" => Some((Rel, Right, false))
    "Rel_Back" => Some((RelBack, Auto, false))
    "BiRel" => Some((BiRel, Auto, false))
    "BiRel_U" | "BiRel_Up" => Some((BiRel, Up, false))
    "BiRel_D" | "BiRel_Down" => Some((BiRel, Down, false))
    "BiRel_L" | "BiRel_Left" => Some((BiRel, Left, false))
    "BiRel_R" | "BiRel_Right" => Some((BiRel, Right, false))
    "RelIndex" => Some((RelIndex, Auto, true))
    _ => None
  }
}

///|
pub fn convert(
  document : @c4_ast.Document,
  id~ : String = "c4",
  limits~ : @limits.C4Limits = @limits.C4Limits::new(),
) -> ConvertResult {
  let diags : Array[@diagrams.Diagnostic] = []
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(@diagrams.Diagnostic::error("mermaid/c4/" + code, msg, span~))
    }
  }
  let mut title : String? = None
  let mut acc_title : String? = None
  let mut acc_descr : String? = None
  let mut grid_spec : @grid.GridSpec? = None
  let mut layout_hint : @c4_model.LayoutHint? = None
  if document.front_matter is Some(fm) {
    let fm_res = @metadata.parse_front_matter_grid(fm)
    grid_spec = fm_res.spec
    for d in fm_res.diagnostics {
      if diags.length() < limits.diagnostics {
        diags.push(d)
      }
    }
  }
  let boundaries : Array[@c4_model.Boundary] = []
  let elements : Array[@c4_model.Element] = []
  let relationships : Array[@c4_model.Relationship] = []
  let boundary_stack : Array[String] = []
  let mut dynamic_seq = 0
  for stmt in document.statements {
    match stmt {
      Title(t, _) => title = Some(t)
      AccTitle(t, _) => acc_title = Some(t)
      AccDescr(d, _) => acc_descr = Some(d)
      Directive(_, _) | Comment(_, _) | Error(_, _) => ()
      BoundaryOpen(name, args, span) => {
        let bid = get_arg(args, 0, ["alias", "id"]).unwrap_or(
          "boundary_" + boundaries.length().to_string(),
        )
        let label = get_arg(args, 1, ["label"]).unwrap_or(bid)
        let btype = get_arg(args, 2, ["type", "techn", "descr"])
        let tags = get_arg(args, 3, ["tags"])
        let link = get_arg(args, 4, ["link"])
        let sprite = get_arg(args, 5, ["sprite"])
        let parent = boundary_stack.last()
        boundaries.push(
          @c4_model.Boundary::new(
            bid,
            label~,
            kind=classify_boundary(name),
            boundary_type?=btype,
            parent?,
            tags?,
            link?,
            sprite?,
            origin=@flowchart.SourceBinding::new("mermaid", "c4", span~),
          ),
        )
        boundary_stack.push(bid)
      }
      BoundaryClose(_) =>
        if !boundary_stack.is_empty() {
          boundary_stack.pop() |> ignore
        }
      MacroCall(name, args, span) =>
        if name == "UpdateLayoutConfig" {
          let shapes = get_arg(args, 0, ["c4shapeinrow", "shapesinrow"]).bind(
            parse_int,
          )
          let bounds = get_arg(args, 1, ["c4boundaryinrow", "boundariesinrow"]).bind(
            parse_int,
          )
          layout_hint = Some(
            @c4_model.LayoutHint::new(
              shapes_in_row?=shapes,
              boundaries_in_row?=bounds,
            ),
          )
        } else if name == "UpdateElementStyle" || name == "UpdateRelStyle" {
          // Presentation directives remain inert for theme consistency.
          ()
        } else if classify_element(name) is Some((ekind, ext, has_tech)) {
          let eid = get_arg(args, 0, ["alias", "id"]).unwrap_or("")
          if eid.is_empty() {
            push_err(
              "invalid-element",
              "Missing element alias in \{name}",
              span,
            )
          } else {
            let label = get_arg(args, 1, ["label"]).unwrap_or(eid)
            let technology = if has_tech {
              get_arg(args, 2, ["techn", "technology", "type"])
            } else {
              get_arg(args, 99, ["techn", "technology"])
            }
            let description = if has_tech {
              get_arg(args, 3, ["descr", "description"])
            } else {
              get_arg(args, 2, ["descr", "description"])
            }
            let sprite = get_arg(args, 99, ["sprite"])
            let tags = get_arg(args, 99, ["tags"])
            let link = get_arg(args, 99, ["link"])
            let parent = boundary_stack.last()
            elements.push(
              @c4_model.Element::new(
                eid,
                label~,
                kind=ekind,
                external=ext,
                technology?,
                description?,
                parent?,
                tags?,
                link?,
                sprite?,
                origin=@flowchart.SourceBinding::new("mermaid", "c4", span~),
              ),
            )
          }
        } else if classify_rel(name) is Some((rkind, hint, is_indexed)) {
          let (idx_opt, src_pos, dst_pos, lbl_pos, tech_pos, descr_pos) = if is_indexed {
            (get_arg(args, 0, ["index"]), 1, 2, 3, 4, 5)
          } else {
            let auto_idx : String? = match get_arg(args, 99, ["index"]) {
              Some(v) => Some(v)
              None =>
                if document.kind == Dynamic {
                  dynamic_seq += 1
                  Some(dynamic_seq.to_string())
                } else {
                  None
                }
            }
            (auto_idx, 0, 1, 2, 3, 4)
          }
          let src = get_arg(args, src_pos, ["from"]).unwrap_or("")
          let dst = get_arg(args, dst_pos, ["to"]).unwrap_or("")
          let label = get_arg(args, lbl_pos, ["label"]).unwrap_or("")
          let technology = get_arg(args, tech_pos, ["techn", "technology"])
          let description = get_arg(args, descr_pos, ["descr", "description"])
          let tags = get_arg(args, 99, ["tags"])
          let link = get_arg(args, 99, ["link"])
          if src.is_empty() || dst.is_empty() {
            push_err(
              "invalid-relationship",
              "Missing source or target in \{name}",
              span,
            )
          } else {
            let rid = "rel" + relationships.length().to_string()
            relationships.push(
              @c4_model.Relationship::new(
                rid,
                src,
                dst,
                label~,
                technology?,
                description?,
                kind=rkind,
                direction_hint=hint,
                index?=idx_opt,
                tags?,
                link?,
                origin=@flowchart.SourceBinding::new("mermaid", "c4", span~),
              ),
            )
          }
        } else {
          push_err("unknown-macro", "Unknown C4 macro: " + name, span)
        }
    }
  }
  let diagram = @c4_model.C4Diagram::new(
    id,
    document.kind,
    elements[:],
    relationships[:],
    boundaries=boundaries[:],
    layout_hint?,
    title?,
    accessibility_title?=acc_title,
    accessibility_description?=acc_descr,
    grid?=grid_spec,
  )
  for
    d in @c4_model.validate(
      diagram,
      nodes_limit=limits.nodes,
      relationships_limit=limits.relationships,
      depth_limit=limits.depth,
      work_limit=limits.work,
    ) {
    if diags.length() < limits.diagnostics {
      diags.push(d)
    }
  }
  { diagram: Some(diagram), diagnostics: ReadOnlyArray::from_array(diags), }
}
