///|
priv struct HtmlBudget {
  limit : Int32
  mut used : Int32
  mut failed : Bool
}

///|
fn HtmlBudget::reserve(self : HtmlBudget, units : Int32) -> Bool {
  if units < 0 || units > self.limit - self.used {
    self.failed = true
    return false
  }
  self.used += units
  true
}

///|
fn HtmlBudget::str(self : HtmlBudget, value : String) -> Json {
  if value.length() > (self.limit - self.used) / 6 {
    self.failed = true
    return Json("")
  }
  ignore(self.reserve(value.length() * 6 + 2))
  Json(value)
}

///|
fn HtmlBudget::number(self : HtmlBudget, value : Int32) -> Json {
  ignore(self.reserve(16))
  Json(value)
}

///|
fn HtmlBudget::object(
  self : HtmlBudget,
  fields : ArrayView[(String, Json)],
) -> Json {
  ignore(self.reserve(fields.length() * 32 + 2))
  Json(Map(fields))
}

///|
fn HtmlBudget::array(self : HtmlBudget, values : ArrayView[Json]) -> Json {
  ignore(self.reserve(values.length() + 2))
  Json(values.to_owned())
}

///|
fn description(node : @model.Node, budget : HtmlBudget) -> String {
  let result = StringBuilder()
  if node.properties.bind(p => p.description) is Some(text) {
    if !budget.reserve(text.length() + 1) {
      return ""
    }
    result.write_string(text)
    result.write_char('\n')
  }
  for event in node.markers.events {
    for (key, value) in event.settings {
      if !budget.reserve(key.length() + value.length() + 3) {
        return ""
      }
      result.write_string(key)
      result.write_string(": ")
      result.write_string(value)
      result.write_char('\n')
    }
  }
  result.to_string()
}

///|
fn endpoint_label(
  node : @animation.GraphNode,
  catalog : @animation.Catalog,
) -> String {
  if node.kind == Message &&
    node.occurrence.bind(key => catalog.occurrence(key)) is Some(occurrence) &&
    occurrence.message is Some(message) {
    let label = if message.label.is_empty() {
      message.sender + " → " + message.receiver
    } else {
      message.label
    }
    return "Message \{occurrence.index+1}: \{label}"
  }
  if !node.label.is_empty() {
    return node.label
  }
  node.swimlane_node
  .map(n => n.id)
  .unwrap_or_else(() => {
    node.source_node.bind(n => n.source.source_id).unwrap_or(node.id)
  })
}

///|
fn playback_data(
  scene : @svg.Scene,
  plan : @animation.PlaybackPlan,
  query_limits : @animation.Limits,
  step_limit : Int32,
  budget : HtmlBudget,
  raster_fonts : Json,
  raster_animation : Json,
  raster_error : String,
  raster_gif_error : String,
) -> Json {
  let steps = []
  for step in plan.steps {
    let groups = step.concurrent_groups
      .iter()
      .map(g => budget.number(g))
      .to_array()
    steps.push(
      budget.object([
        ("reversed", Json(step.reversed)),
        ("visit", Json(step.visit)),
        ("ordinal", budget.number(step.ordinal)),
        ("key", budget.str(step.occurrence.key)),
        ("start_ms", budget.str(step.start_ms.to_string())),
        ("duration_ms", budget.str(step.duration_ms.to_string())),
        ("groups", budget.array(groups)),
      ]),
    )
    if budget.failed {
      return Json(null)
    }
  }
  let paths = []
  for binding in scene.paths {
    paths.push(
      budget.object([
        (
          "label",
          budget.str(
            match binding.occurrence.kind {
              Architecture(c) => c.label.unwrap_or("")
              AgentFlow(e) => e.label
              Er(r) => r.label
              Requirement(r) => r.kind.token()
              GitGraph(e) => e.id
              C4(r) => r.label
              State(c) => c.label
              Flowchart(c) => c.label
              _ =>
                binding.occurrence.swimlane_connection
                .map(c => c.label)
                .unwrap_or("")
            },
          ),
        ),
        (
          "reversed",
          Json(
            match binding.occurrence.kind {
              Architecture(c) => c.source_head && !c.target_head
              State(c) => c.direction == Backward
              Flowchart(c) => c.direction == Backward
              _ =>
                binding.occurrence.swimlane_connection
                .map(c => c.direction == Backward)
                .unwrap_or(false)
            },
          ),
        ),
        ("key", budget.str(binding.occurrence.key)),
        ("id", budget.str(binding.id)),
        ("index", budget.number(binding.occurrence.index)),
        (
          "kind",
          budget.str(
            if binding.occurrence.kind is State(_) {
              "state"
            } else if binding.occurrence.kind is Architecture(_) {
              "architecture"
            } else if binding.occurrence.kind is AgentFlow(_) {
              "agentflow"
            } else if binding.occurrence.kind is Er(_) {
              "er"
            } else if binding.occurrence.kind is Requirement(_) {
              "requirement"
            } else if binding.occurrence.kind is GitGraph(_) {
              "gitgraph"
            } else if binding.occurrence.kind is C4(_) {
              "c4"
            } else if binding.occurrence.kind is Flowchart(_) {
              "flowchart"
            } else if binding.occurrence.swimlane_connection is Some(_) {
              "swimlane"
            } else if binding.occurrence.flow is Some(_) {
              "bpmn"
            } else if binding.occurrence.railroad_connector is Some(_) {
              "railroad"
            } else if binding.occurrence.data_member is Some(_) {
              "data"
            } else {
              "sequence"
            },
          ),
        ),
        (
          "connection",
          match binding.occurrence {
            { kind: Architecture(c), .. } => budget.str(c.id)
            { kind: AgentFlow(e), .. } => budget.str(e.id)
            { kind: Er(r), .. } => budget.str(r.id)
            { kind: Requirement(r), .. } => budget.str(r.id)
            { kind: GitGraph(e), .. } => budget.str(e.id)
            { kind: C4(r), .. } => budget.str(r.id)
            { kind: State(c), .. } => budget.str(c.id)
            { kind: Flowchart(c), .. } => budget.str(c.id)
            { swimlane_connection: Some(c), .. } => budget.str(c.id)
            { flow: Some(f), .. } => budget.str(f.id)
            { railroad_connector: Some(c), .. } => budget.str(c.id)
            { data_member: Some(m), .. } => budget.str(m.id)
            _ => Json(null)
          },
        ),
      ]),
    )
    if budget.failed {
      return Json(null)
    }
  }
  let nodes = []
  for node in scene.catalog.graph.nodes {
    let kind = match node.kind {
      StateNode(_) | StateRegion(_) | StateNote(_) => "state"
      Bpmn(_) => "bpmn"
      SwimlaneNode | SwimlaneGroup | SwimlaneLane => "swimlane"
      FlowchartNode(_) | FlowchartGroup | FlowchartLane | FlowchartNote(_) =>
        "flowchart"
      ArchitectureService | ArchitectureJunction | ArchitectureGroup =>
        "architecture"
      AgentFlowFlow | AgentFlowStep | AgentFlowConnector => "agentflow"
      ErEntity => "er"
      RequirementNode | RequirementElement => "requirement"
      GitGraphCommit => "gitgraph"
      C4Boundary | C4Element => "c4"
      Message => "message"
      RailroadPoint => "point"
      DataValue => "data"
      _ => "control"
    }
    let detail = match node.kind {
      StateNode(n) =>
        "State role: " +
        n.role.to_repr().to_string() +
        ". Structural illustration only.\n" +
        n.descriptions.join("\n")
      StateNote(note) => note.text
      StateRegion(region) =>
        "Concurrent region. Separator: " +
        region.separator.to_repr().to_string() +
        ". Ownership creates no transitions."
      FlowchartNode(n) =>
        "Control role: " +
        n.role.to_repr().to_string() +
        ". Structural illustration only."
      FlowchartNote(note) => note.text
      FlowchartRegion(region, _) =>
        "Control region: " +
        region.kind.to_repr().to_string() +
        ". " +
        region.condition.unwrap_or("") +
        " " +
        region.join_specification.unwrap_or("")
      _ => node.source_node.map(n => description(n, budget)).unwrap_or("")
    }
    nodes.push(
      budget.object([
        (
          "primary",
          Json(
            node.swimlane_node is Some(_) ||
            node.kind is FlowchartNode(_) ||
            node.kind is StateNode(_),
          ),
        ),
        ("id", budget.str(node.id)),
        ("label", budget.str(endpoint_label(node, scene.catalog))),
        ("kind", budget.str(kind)),
        (
          "occurrence",
          node.occurrence.map(k => budget.str(k)).unwrap_or(Json(null)),
        ),
        ("description", budget.str(detail)),
      ]),
    )
    if budget.failed {
      return Json(null)
    }
  }
  let edges = []
  for edge in scene.catalog.graph.edges {
    let kind = match edge.kind {
      SequenceFlow => "sequence"
      MessageFlow => "message"
      Order => "order"
      SwimlaneFlow => "swimlane"
      StateTransition => "state"
      FlowchartFlow => "flowchart"
      ArchitectureFlow => "architecture"
      AgentFlowEdge => "agentflow"
      ErRelationship => "er"
      RequirementRelationship => "requirement"
      GitGraphEdge => "gitgraph"
      C4Relationship => "c4"
      Undirected => "undirected"
      Railroad => "railroad"
      Containment => "containment"
    }
    edges.push(
      budget.object([
        ("reversed", Json(edge.reversed)),
        ("kind", budget.str(kind)),
        ("source", budget.str(edge.source)),
        ("target", budget.str(edge.target)),
        (
          "occurrence",
          edge.occurrence.map(k => budget.str(k)).unwrap_or(Json(null)),
        ),
      ]),
    )
    if budget.failed {
      return Json(null)
    }
  }
  let outside = []
  match scene.catalog.source {
    State(view) =>
      for
        id in view.states
        .map(s => s.id)
        .iter()
        .concat(view.regions.map(r => r.id).iter())
        .concat(view.notes.map(n => n.id).iter()) {
        if scene.catalog.graph.lookup(id) is Err(OutsideView(_)) {
          outside.push(budget.str(id))
        }
      }
    Flowchart(view) =>
      for
        id in view.nodes
        .map(n => n.id)
        .iter()
        .concat(view.groups.map(g => g.id).iter())
        .concat(view.notes.map(n => n.id).iter())
        .concat(view.regions.map(r => r.id).iter()) {
        if scene.catalog.graph.lookup(id) is Err(OutsideView(_)) {
          outside.push(budget.str(id))
        }
      }
    Swimlane(view) => {
      for node in view.nodes {
        if scene.catalog.graph.lookup(node.id) is Err(OutsideView(_)) {
          outside.push(budget.str(node.id))
        }
      }
      for group in view.groups {
        if scene.catalog.graph.lookup(group.id) is Err(OutsideView(_)) {
          outside.push(budget.str(group.id))
        }
      }
    }
    _ => ()
  }
  let node_bindings = []
  for binding in scene.nodes {
    let value = match binding.kind {
      State(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("state")),
          ("id", budget.str(id)),
        ])
      Architecture(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("architecture")),
          ("id", budget.str(id)),
        ])
      AgentFlow(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("agentflow")),
          ("id", budget.str(id)),
        ])
      Er(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("er")),
          ("id", budget.str(id)),
        ])
      Requirement(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("requirement")),
          ("id", budget.str(id)),
        ])
      GitGraph(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("gitgraph")),
          ("id", budget.str(id)),
        ])
      C4(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("c4")),
          ("id", budget.str(id)),
        ])
      Flowchart(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("flowchart")),
          ("id", budget.str(id)),
        ])
      Swimlane(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("swimlane")),
          ("id", budget.str(id)),
        ])
      Bpmn(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("bpmn")),
          ("id", budget.str(id)),
        ])
      Message(index) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("message")),
          ("index", budget.number(index)),
        ])
      Frame(index) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("frame")),
          ("index", budget.number(index)),
        ])
      RailroadTerm(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("term")),
          ("id", budget.str(id)),
        ])
      DataRow(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("row")),
          ("id", budget.str(id)),
        ])
      DataBox(id) =>
        budget.object([
          ("endpoint", budget.str(binding.endpoint)),
          ("kind", budget.str("box")),
          ("id", budget.str(id)),
        ])
    }
    node_bindings.push(value)
    if budget.failed {
      return Json(null)
    }
  }
  budget.object([
    ("version", budget.number(1)),
    ("step_limit", budget.number(step_limit)),
    ("view_id", budget.str(scene.catalog.view_id)),
    ("kind", budget.str(scene.catalog.source.kind_name())),
    ("canonical", budget.str(scene.canonical_svg)),
    ("raster_fonts", budget.str(raster_fonts.stringify())),
    ("raster_animation", budget.str(raster_animation.stringify())),
    ("raster_error", budget.str(raster_error)),
    ("raster_gif_error", budget.str(raster_gif_error)),
    ("accent", budget.str("#2563eb")),
    (
      "plan",
      budget.object([
        (
          "mode",
          budget.str(
            if plan.mode == Illustrative {
              "illustrative"
            } else {
              "finite"
            },
          ),
        ),
        ("duration_ms", budget.str(plan.duration_ms.to_string())),
        ("steps", budget.array(steps)),
      ]),
    ),
    ("paths", budget.array(paths)),
    ("node_bindings", budget.array(node_bindings)),
    ("outside", budget.array(outside)),
    (
      "graph",
      budget.object([
        ("nodes", budget.array(nodes)),
        ("edges", budget.array(edges)),
      ]),
    ),
    (
      "query_limits",
      budget.object([
        ("nodes", budget.number(query_limits.nodes)),
        ("edges", budget.number(query_limits.edges)),
        ("results", budget.number(query_limits.results)),
        ("work", budget.number(query_limits.work)),
      ]),
    ),
  ])
}

///|
fn safe_script_json(data : Json) -> String {
  data
  .stringify()
  .replace_all(old="<", new="\\u003c")
  .replace_all(old=">", new="\\u003e")
  .replace_all(old="&", new="\\u0026")
  .replace_all(old="\u2028", new="\\u2028")
  .replace_all(old="\u2029", new="\\u2029")
}
