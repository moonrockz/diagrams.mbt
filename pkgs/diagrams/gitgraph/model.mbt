///|
/// Immutable domain model for Mermaid GitGraph (`gitGraph`) commit DAGs.
pub let diagnostic_codes : ReadOnlyArray[String] = [
  "gitgraph/duplicate-branch", "gitgraph/duplicate-commit", "gitgraph/duplicate-edge",
  "gitgraph/missing-branch", "gitgraph/missing-commit", "gitgraph/invalid-limits",
  "gitgraph/model-limit",
]

///|
#derive(Eq, Debug)
pub(all) enum Orientation {
  LR
  TB
  BT
}

///|
pub extend Orientation with Eq::{equal, not_equal}

///|
pub extend Orientation with @debug.Debug::{to_repr}

///|
pub fn Orientation::parse(value : String) -> Orientation? {
  match value.trim(chars=" \t\r\n").to_upper().to_owned() {
    "LR" => Some(LR)
    "TB" => Some(TB)
    "BT" => Some(BT)
    _ => None
  }
}

///|
pub fn Orientation::token(self : Orientation) -> String {
  match self {
    LR => "LR"
    TB => "TB"
    BT => "BT"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum CommitType {
  Normal
  Reverse
  Highlight
}

///|
pub extend CommitType with Eq::{equal, not_equal}

///|
pub extend CommitType with @debug.Debug::{to_repr}

///|
pub fn CommitType::parse(value : String) -> CommitType? {
  match value.trim(chars=" \t\r\n").to_upper().to_owned() {
    "NORMAL" => Some(Normal)
    "REVERSE" => Some(Reverse)
    "HIGHLIGHT" => Some(Highlight)
    _ => None
  }
}

///|
pub fn CommitType::token(self : CommitType) -> String {
  match self {
    Normal => "NORMAL"
    Reverse => "REVERSE"
    Highlight => "HIGHLIGHT"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum EdgeKind {
  Parent
  Merge
  CherryPick
}

///|
pub extend EdgeKind with Eq::{equal, not_equal}

///|
pub extend EdgeKind with @debug.Debug::{to_repr}

///|
#derive(Eq, Debug)
pub struct Branch {
  id : String
  name : String
  order : Int32?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Branch with Eq::{equal, not_equal}

///|
pub extend Branch with @debug.Debug::{to_repr}

///|
pub fn Branch::new(
  id : String,
  name~ : String = id,
  order? : Int32,
  origin? : @flowchart.SourceBinding,
) -> Branch {
  { id, name, order, origin, }
}

///|
pub fn Branch::with_name(self : Branch, name : String) -> Branch {
  { ..self, name, }
}

///|
#derive(Eq, Debug)
pub struct Commit {
  id : String
  branch : String
  commit_type : CommitType
  tag : String?
  parents : ReadOnlyArray[String]
  cherry_pick_parent : String?
  origin : @flowchart.SourceBinding?
}

///|
pub extend Commit with Eq::{equal, not_equal}

///|
pub extend Commit with @debug.Debug::{to_repr}

///|
pub fn Commit::new(
  id : String,
  branch : String,
  commit_type~ : CommitType = Normal,
  tag? : String,
  parents~ : ArrayView[String] = [],
  cherry_pick_parent? : String,
  origin? : @flowchart.SourceBinding,
) -> Commit {
  {
    id,
    branch,
    commit_type,
    tag,
    parents: ReadOnlyArray::from_iter(parents.iter()),
    cherry_pick_parent,
    origin,
  }
}

///|
pub fn Commit::with_tag(self : Commit, tag : String?) -> Commit {
  { ..self, tag, }
}

///|
#derive(Eq, Debug)
pub struct Edge {
  id : String
  source : String
  target : String
  kind : EdgeKind
  origin : @flowchart.SourceBinding?
}

///|
pub extend Edge with Eq::{equal, not_equal}

///|
pub extend Edge with @debug.Debug::{to_repr}

///|
pub fn Edge::new(
  id : String,
  source : String,
  target : String,
  kind~ : EdgeKind = Parent,
  origin? : @flowchart.SourceBinding,
) -> Edge {
  { id, source, target, kind, origin, }
}

///|
#derive(Eq, Debug)
pub struct GitGraph {
  id : String
  orientation : Orientation
  branches : ReadOnlyArray[Branch]
  commits : ReadOnlyArray[Commit]
  edges : ReadOnlyArray[Edge]
  title : String?
  accessibility_title : String?
  accessibility_description : String?
}

///|
pub extend GitGraph with Eq::{equal, not_equal}

///|
pub extend GitGraph with @debug.Debug::{to_repr}

///|
pub fn GitGraph::new(
  id : String,
  branches : ArrayView[Branch],
  commits : ArrayView[Commit],
  edges : ArrayView[Edge],
  orientation~ : Orientation = LR,
  title? : String,
  accessibility_title? : String,
  accessibility_description? : String,
) -> GitGraph {
  {
    id,
    orientation,
    branches: ReadOnlyArray::from_iter(branches.iter()),
    commits: ReadOnlyArray::from_iter(commits.iter()),
    edges: ReadOnlyArray::from_iter(edges.iter()),
    title,
    accessibility_title,
    accessibility_description,
  }
}

///|
pub fn GitGraph::with_branches(
  self : GitGraph,
  branches : ArrayView[Branch],
) -> GitGraph {
  { ..self, branches: ReadOnlyArray::from_iter(branches.iter()), }
}

///|
pub fn GitGraph::with_commits(
  self : GitGraph,
  commits : ArrayView[Commit],
) -> GitGraph {
  { ..self, commits: ReadOnlyArray::from_iter(commits.iter()), }
}

///|
pub fn GitGraph::with_edges(
  self : GitGraph,
  edges : ArrayView[Edge],
) -> GitGraph {
  { ..self, edges: ReadOnlyArray::from_iter(edges.iter()), }
}

///|
/// Bounded structural validation for a GitGraph commit DAG.
pub fn validate(
  model : GitGraph,
  commits_limit~ : Int32 = 10000,
  edges_limit~ : Int32 = 50000,
  work_limit~ : Int32 = 1000000,
) -> ReadOnlyArray[@diagrams.Diagnostic] {
  let out : Array[@diagrams.Diagnostic] = []
  let mut work = 0
  if commits_limit <= 0 || edges_limit <= 0 || work_limit <= 0 {
    return [
      @diagrams.Diagnostic::error(
        "gitgraph/invalid-limits", "GitGraph limits must be positive",
      ),
    ]
  }
  if model.commits.length() > commits_limit ||
    model.edges.length() > edges_limit {
    return [
      @diagrams.Diagnostic::error(
        "gitgraph/model-limit", "GitGraph commit or edge limit exceeded",
      ),
    ]
  }
  fn push_err(code : String, msg : String) {
    if out.length() < 256 {
      out.push(@diagrams.Diagnostic::error("gitgraph/" + code, msg))
    }
  }
  let branches : Map[String, Bool] = Map([])
  for b in model.branches {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if b.id.is_empty() || branches.contains(b.id) {
      push_err("duplicate-branch", "Duplicate or empty branch ID: " + b.id)
    } else {
      branches[b.id] = true
    }
  }
  let commits : Map[String, Bool] = Map([])
  for c in model.commits {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if c.id.is_empty() || commits.contains(c.id) {
      push_err("duplicate-commit", "Duplicate or empty commit ID: " + c.id)
    } else {
      commits[c.id] = true
    }
    if !branches.contains(c.branch) {
      push_err(
        "missing-branch",
        "Commit '\{c.id}' references missing branch '\{c.branch}'",
      )
    }
  }
  for c in model.commits {
    for p in c.parents {
      if !commits.contains(p) {
        push_err(
          "missing-commit",
          "Commit '\{c.id}' references missing parent '\{p}'",
        )
      }
    }
    if c.cherry_pick_parent is Some(cp) && !commits.contains(cp) {
      push_err(
        "missing-commit",
        "Commit '\{c.id}' references missing cherry-pick source '\{cp}'",
      )
    }
  }
  let edge_ids : Map[String, Bool] = Map([])
  for e in model.edges {
    work += 1
    if work > work_limit {
      push_err("model-limit", "Validation work budget exhausted")
      return ReadOnlyArray::from_array(out)
    }
    if e.id.is_empty() || edge_ids.contains(e.id) {
      push_err("duplicate-edge", "Duplicate or empty edge ID: " + e.id)
    } else {
      edge_ids[e.id] = true
    }
    if !commits.contains(e.source) {
      push_err("missing-commit", "Missing edge source commit: " + e.source)
    }
    if !commits.contains(e.target) {
      push_err("missing-commit", "Missing edge target commit: " + e.target)
    }
  }
  ReadOnlyArray::from_array(out)
}
