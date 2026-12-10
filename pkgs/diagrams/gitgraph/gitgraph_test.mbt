///|
test "validates clean GitGraph DAG and detects missing branch" {
  let main_b = @gitgraph.Branch::new("main")
  let feat_b = @gitgraph.Branch::new("feature", order=1)
  let c0 = @gitgraph.Commit::new("c0", "main", tag="v0.1")
  let c1 = @gitgraph.Commit::new(
    "c1",
    "feature",
    commit_type=@gitgraph.CommitType::Highlight,
    parents=["c0"],
  )
  let e0 = @gitgraph.Edge::new(
    "e0",
    "c0",
    "c1",
    kind=@gitgraph.EdgeKind::Parent,
  )
  let valid = @gitgraph.GitGraph::new("repo", [main_b, feat_b], [c0, c1], [e0])
  assert_eq(@gitgraph.validate(valid).length(), 0)
  let bad = @gitgraph.GitGraph::new("repo", [main_b], [c0, c1], [e0])
  assert_true(
    @gitgraph.validate(bad).iter().any(d => d.code == "gitgraph/missing-branch"),
  )
}
