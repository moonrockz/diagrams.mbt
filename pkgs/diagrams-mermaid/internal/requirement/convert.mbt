///|
pub struct ConvertResult {
  diagram : @requirement_model.RequirementDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub fn convert(
  document : @requirement_ast.Document,
  id~ : String = "requirement",
  limits~ : @limits.RequirementLimits = @limits.RequirementLimits::new(),
) -> ConvertResult {
  let diags : Array[@diagrams.Diagnostic] = []
  let mut direction = @flowchart.Direction::TB
  let mut title : String? = None
  let mut acc_title : String? = None
  let mut acc_descr : String? = None
  let mut grid_spec : @grid.GridSpec? = None
  if document.front_matter is Some(fm) {
    let fm_res = @metadata.parse_front_matter_grid(fm)
    grid_spec = fm_res.spec
    for d in fm_res.diagnostics {
      if diags.length() < limits.diagnostics {
        diags.push(d)
      }
    }
  }
  let requirements : Array[@requirement_model.Requirement] = []
  let elements : Array[@requirement_model.Element] = []
  let relationships : Array[@requirement_model.Relationship] = []
  let known : Map[String, Bool] = Map([])
  for stmt in document.statements {
    match stmt {
      Direction(d, _) => direction = d
      Title(t, _) => title = Some(t)
      AccTitle(t, _) => acc_title = Some(t)
      AccDescr(d, _) => acc_descr = Some(d)
      Directive(_, _) | Comment(_, _) | Error(_, _) => ()
      RequirementDecl(kind, name, req_id, text, risk, verify, placement, span) => {
        known[name] = true
        requirements.push(
          @requirement_model.Requirement::new(
            name,
            name~,
            kind~,
            req_id?,
            text?,
            risk?,
            verify_method?=verify,
            placement?,
            origin=@flowchart.SourceBinding::new(
              "mermaid",
              "requirement",
              span~,
            ),
          ),
        )
      }
      ElementDecl(name, elem_type, doc_ref, placement, span) => {
        known[name] = true
        elements.push(
          @requirement_model.Element::new(
            name,
            name~,
            element_type?=elem_type,
            doc_ref?,
            placement?,
            origin=@flowchart.SourceBinding::new(
              "mermaid",
              "requirement",
              span~,
            ),
          ),
        )
      }
      RelationshipDecl(src, dst, rkind, span) => {
        if !known.contains(src) {
          known[src] = true
          elements.push(
            @requirement_model.Element::new(
              src,
              name=src,
              origin=@flowchart.SourceBinding::new(
                "mermaid",
                "requirement",
                span~,
              ),
            ),
          )
        }
        if !known.contains(dst) {
          known[dst] = true
          elements.push(
            @requirement_model.Element::new(
              dst,
              name=dst,
              origin=@flowchart.SourceBinding::new(
                "mermaid",
                "requirement",
                span~,
              ),
            ),
          )
        }
        let rid = "rel" + relationships.length().to_string()
        relationships.push(
          @requirement_model.Relationship::new(
            rid,
            src,
            dst,
            kind=rkind,
            origin=@flowchart.SourceBinding::new(
              "mermaid",
              "requirement",
              span~,
            ),
          ),
        )
      }
    }
  }
  let diagram = @requirement_model.RequirementDiagram::new(
    id,
    requirements[:],
    elements[:],
    relationships[:],
    direction~,
    title?,
    accessibility_title?=acc_title,
    accessibility_description?=acc_descr,
    grid?=grid_spec,
  )
  for
    d in @requirement_model.validate(
      diagram,
      nodes_limit=limits.nodes,
      relationships_limit=limits.relationships,
      work_limit=limits.work,
    ) {
    if diags.length() < limits.diagnostics {
      diags.push(d)
    }
  }
  { diagram: Some(diagram), diagnostics: ReadOnlyArray::from_array(diags), }
}
