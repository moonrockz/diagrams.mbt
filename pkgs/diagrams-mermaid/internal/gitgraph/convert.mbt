///|
pub struct ConvertResult {
  diagram : @gitgraph_model.GitGraph?
  diagnostics : ReadOnlyArray[@diagrams.Diagnostic]
}

///|
pub fn convert(
  document : @gitgraph_ast.Document,
  id~ : String = "gitgraph",
  limits~ : @limits.GitGraphLimits = @limits.GitGraphLimits::new(),
) -> ConvertResult {
  let diags : Array[@diagrams.Diagnostic] = []
  fn push_err(code : String, msg : String, span : @diagrams.Span) {
    if diags.length() < limits.diagnostics {
      diags.push(
        @diagrams.Diagnostic::error("mermaid/gitgraph/" + code, msg, span~),
      )
    }
  }
  let mut title : String? = None
  let mut acc_title : String? = None
  let mut acc_descr : String? = None
  let branches : Array[@gitgraph_model.Branch] = [
    @gitgraph_model.Branch::new("main"),
  ]
  let branch_heads : Map[String, String?] = Map([("main", None)])
  let mut active_branch = "main"
  let commits : Array[@gitgraph_model.Commit] = []
  let commit_ids : Map[String, Bool] = Map([])
  let edges : Array[@gitgraph_model.Edge] = []
  let mut seq = 0
  fn next_commit_id(explicit : String?) -> String {
    match explicit {
      Some(cid) if !cid.is_empty() => {
        seq += 1
        cid
      }
      _ => {
        let cid = "\{seq}-c\{seq}"
        seq += 1
        cid
      }
    }
  }
  fn add_edge(
    src : String,
    dst : String,
    kind : @gitgraph_model.EdgeKind,
    span : @diagrams.Span,
  ) {
    let eid = "e" + edges.length().to_string()
    edges.push(
      @gitgraph_model.Edge::new(
        eid,
        src,
        dst,
        kind~,
        origin=@flowchart.SourceBinding::new("mermaid", "gitgraph", span~),
      ),
    )
  }
  for stmt in document.statements {
    match stmt {
      Title(t, _) => title = Some(t)
      AccTitle(t, _) => acc_title = Some(t)
      AccDescr(d, _) => acc_descr = Some(d)
      Directive(_, _) | Comment(_, _) | Error(_, _) => ()
      Branch(name, order, span) =>
        if branch_heads.contains(name) {
          push_err("duplicate-branch", "Branch already exists: " + name, span)
        } else {
          let head = branch_heads.get(active_branch).unwrap_or(None)
          branches.push(
            @gitgraph_model.Branch::new(
              name,
              name~,
              order?,
              origin=@flowchart.SourceBinding::new("mermaid", "gitgraph", span~),
            ),
          )
          branch_heads[name] = head
          active_branch = name
        }
      Checkout(name, span) =>
        if branch_heads.contains(name) {
          active_branch = name
        } else {
          push_err(
            "unknown-branch",
            "Cannot checkout unknown branch: " + name,
            span,
          )
        }
      Commit(explicit_id, ctype, tag, span) => {
        let cid = next_commit_id(explicit_id)
        if commit_ids.contains(cid) {
          push_err("duplicate-commit", "Duplicate commit ID: " + cid, span)
          continue
        }
        let parents : Array[String] = []
        if branch_heads.get(active_branch).unwrap_or(None) is Some(prev) {
          parents.push(prev)
          add_edge(prev, cid, Parent, span)
        }
        commit_ids[cid] = true
        commits.push(
          @gitgraph_model.Commit::new(
            cid,
            active_branch,
            commit_type=ctype.unwrap_or(Normal),
            tag?,
            parents=parents[:],
            origin=@flowchart.SourceBinding::new("mermaid", "gitgraph", span~),
          ),
        )
        branch_heads[active_branch] = Some(cid)
      }
      Merge(from_branch, explicit_id, ctype, tag, span) => {
        guard branch_heads.get(from_branch) is Some(from_head_opt) else {
          push_err(
            "unknown-branch",
            "Cannot merge unknown branch: " + from_branch,
            span,
          )
          continue
        }
        if from_branch == active_branch {
          push_err(
            "self-merge",
            "Cannot merge branch '\{from_branch}' into itself",
            span,
          )
          continue
        }
        guard from_head_opt is Some(from_head) else {
          push_err(
            "empty-merge",
            "Cannot merge branch '\{from_branch}' with no commits",
            span,
          )
          continue
        }
        let cid = next_commit_id(explicit_id)
        if commit_ids.contains(cid) {
          push_err("duplicate-commit", "Duplicate commit ID: " + cid, span)
          continue
        }
        let parents : Array[String] = []
        if branch_heads.get(active_branch).unwrap_or(None) is Some(prev) {
          parents.push(prev)
          add_edge(prev, cid, Parent, span)
        }
        if !parents.contains(from_head) {
          parents.push(from_head)
          add_edge(from_head, cid, Merge, span)
        }
        commit_ids[cid] = true
        commits.push(
          @gitgraph_model.Commit::new(
            cid,
            active_branch,
            commit_type=ctype.unwrap_or(Normal),
            tag?,
            parents=parents[:],
            origin=@flowchart.SourceBinding::new("mermaid", "gitgraph", span~),
          ),
        )
        branch_heads[active_branch] = Some(cid)
      }
      CherryPick(src_id, _parent, tag, span) => {
        if !commit_ids.contains(src_id) {
          push_err(
            "unknown-commit",
            "Cannot cherry-pick unknown commit: " + src_id,
            span,
          )
          continue
        }
        let cid = next_commit_id(None)
        let parents : Array[String] = []
        if branch_heads.get(active_branch).unwrap_or(None) is Some(prev) {
          parents.push(prev)
          add_edge(prev, cid, Parent, span)
        }
        add_edge(src_id, cid, CherryPick, span)
        commit_ids[cid] = true
        commits.push(
          @gitgraph_model.Commit::new(
            cid,
            active_branch,
            commit_type=Normal,
            tag?,
            parents=parents[:],
            cherry_pick_parent=src_id,
            origin=@flowchart.SourceBinding::new("mermaid", "gitgraph", span~),
          ),
        )
        branch_heads[active_branch] = Some(cid)
      }
    }
  }
  let diagram = @gitgraph_model.GitGraph::new(
    id,
    branches[:],
    commits[:],
    edges[:],
    orientation=document.orientation,
    title?,
    accessibility_title?=acc_title,
    accessibility_description?=acc_descr,
  )
  for
    d in @gitgraph_model.validate(
      diagram,
      commits_limit=limits.commits,
      edges_limit=limits.edges,
      work_limit=limits.work,
    ) {
    if diags.length() < limits.diagnostics {
      diags.push(d)
    }
  }
  { diagram: Some(diagram), diagnostics: ReadOnlyArray::from_array(diags), }
}
