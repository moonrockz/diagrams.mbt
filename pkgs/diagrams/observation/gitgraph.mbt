///|
/// GitGraph elements: branches own their commits; edges sit at root.
#derive(Eq, Debug)
pub(all) enum GitGraphElement {
  Diagram(String)
  Branch(@gitgraph.Branch)
  Commit(@gitgraph.Commit)
  Edge(@gitgraph.Edge)
}

///|
pub extend GitGraphElement with Eq::{equal, not_equal}

///|
pub extend GitGraphElement with @debug.Debug::{to_repr}

///|
pub fn GitGraphElement::kind_name(self : GitGraphElement) -> String {
  match self {
    Diagram(_) => "diagram"
    Branch(_) => "branch"
    Commit(_) => "commit"
    Edge(_) => "edge"
  }
}

///|
pub fn GitGraphElement::id(self : GitGraphElement) -> String? {
  match self {
    Diagram(id) => Some(id)
    Branch(v) => Some(v.id)
    Commit(v) => Some(v.id)
    Edge(v) => Some(v.id)
  }
}

///|
/// Index a GitGraph diagram. Branches own their commits; edges sit at root.
pub fn Tree::gitgraph(
  view : @gitgraph.GitGraph,
  limits~ : IndexLimits = IndexLimits::new(),
  revision~ : Int32 = 0,
) -> Result[Tree, String] {
  let b = Builder::new(GitGraph(Diagram(view.id)), limits)
  for br in view.branches {
    let idx = b.add(
      GitGraph(Branch(br)),
      span=binding_span(br.origin),
      slot=b.slot("branch"),
    )
    b.register("branch", br.id, idx)
  }
  for c in view.commits {
    let idx = b.add(
      GitGraph(Commit(c)),
      span=binding_span(c.origin),
      slot=b.slot("commit"),
    )
    b.own(idx, b.container("branch", c.branch))
  }
  for e in view.edges {
    b.add(GitGraph(Edge(e)), span=binding_span(e.origin), slot=b.slot("edge"))
    |> ignore
  }
  b.finish(revision)
}
