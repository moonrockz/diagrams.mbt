///|
test "observation cursor and walk cover GitGraph branches, commits and edges" {
  let b_main = @gitgraph.Branch::new("main")
  let b_dev = @gitgraph.Branch::new("dev")
  let c0 = @gitgraph.Commit::new("c0", "main")
  let c1 = @gitgraph.Commit::new("c1", "dev", parents=["c0"])
  let e0 = @gitgraph.Edge::new("e0", "c0", "c1")
  let diag = @gitgraph.GitGraph::new("repo", [b_main, b_dev], [c0, c1], [e0])
  let tree = @observation.Tree::of(@render.Diagram::GitGraph(diag)).unwrap()
  let kinds : Array[String] = []
  let outcome = tree.walk(obs => {
    if obs.phase == Enter {
      kinds.push(obs.element.family() + ":" + obs.element.kind_name())
    }
    Continue
  })
  assert_eq(outcome, Completed)
  assert_eq(kinds, [
    "gitgraph:diagram", "gitgraph:branch", "gitgraph:commit", "gitgraph:branch",
    "gitgraph:commit", "gitgraph:edge",
  ])
}
