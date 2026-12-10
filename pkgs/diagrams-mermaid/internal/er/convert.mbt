///|
pub struct ConvertResult {
  diagram : @er_model.ErDiagram?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub fn convert(
  document : @er_ast.Document,
  id~ : String = "er",
  limits~ : @limits.ErLimits = @limits.ErLimits::new(),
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
  let entity_order : Array[String] = []
  let entity_map : Map[String, @er_model.Entity] = Map([])
  let relationships : Array[@er_model.Relationship] = []
  fn ensure_entity(eid : String, span : @diagrams.Span) {
    if !entity_map.contains(eid) {
      entity_order.push(eid)
      entity_map[eid] = @er_model.Entity::new(
        eid,
        origin=@flowchart.SourceBinding::new("mermaid", "er", span~),
      )
    }
  }
  for stmt in document.statements {
    match stmt {
      Direction(d, _) => direction = d
      Title(t, _) => title = Some(t)
      AccTitle(t, _) => acc_title = Some(t)
      AccDescr(d, _) => acc_descr = Some(d)
      Directive(_, _) | Comment(_, _) | Error(_, _) => ()
      EntityDecl(eid, alias_opt, attr_decls, placement, span) => {
        let attrs : Array[@er_model.Attribute] = []
        for a in attr_decls {
          attrs.push(
            @er_model.Attribute::new(
              a.type_name,
              a.name,
              keys=a.keys[:],
              comment?=a.comment,
            ),
          )
        }
        match entity_map.get(eid) {
          Some(existing) => {
            let merged_attrs : Array[@er_model.Attribute] = []
            for a in existing.attributes {
              merged_attrs.push(a)
            }
            for a in attrs {
              merged_attrs.push(a)
            }
            let merged_alias = match alias_opt {
              Some(a) => Some(a)
              None => existing.label
            }
            let merged_placement = match placement {
              Some(p) => Some(p)
              None => existing.placement
            }
            entity_map[eid] = existing
              .with_label(merged_alias)
              .with_attributes(merged_attrs[:])
              .with_placement(merged_placement)
          }
          None => {
            entity_order.push(eid)
            entity_map[eid] = @er_model.Entity::new(
              eid,
              label?=alias_opt,
              attributes=attrs[:],
              placement?,
              origin=@flowchart.SourceBinding::new("mermaid", "er", span~),
            )
          }
        }
      }
      RelationshipDecl(left, lc, ident, rc, right, label, span) => {
        ensure_entity(left, span)
        ensure_entity(right, span)
        let rid = "r" + relationships.length().to_string()
        relationships.push(
          @er_model.Relationship::new(
            rid,
            left,
            right,
            left_cardinality=lc,
            right_cardinality=rc,
            identifying=ident,
            label~,
            origin=@flowchart.SourceBinding::new("mermaid", "er", span~),
          ),
        )
      }
    }
  }
  let entities : Array[@er_model.Entity] = []
  for eid in entity_order {
    if entity_map.get(eid) is Some(e) {
      entities.push(e)
    }
  }
  let diagram = @er_model.ErDiagram::new(
    id,
    entities[:],
    relationships[:],
    direction~,
    title?,
    accessibility_title?=acc_title,
    accessibility_description?=acc_descr,
    grid?=grid_spec,
  )
  for
    d in @er_model.validate(
      diagram,
      entities_limit=limits.entities,
      relationships_limit=limits.relationships,
      work_limit=limits.work,
    ) {
    if diags.length() < limits.diagnostics {
      diags.push(d)
    }
  }
  { diagram: Some(diagram), diagnostics: ReadOnlyArray::from_array(diags), }
}
