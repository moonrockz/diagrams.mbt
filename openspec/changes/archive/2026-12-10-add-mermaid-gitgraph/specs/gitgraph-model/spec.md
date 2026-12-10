## ADDED Requirements

### Requirement: Immutable GitGraph DAG model
The library SHALL provide `moonrockz/diagrams/gitgraph` with immutable `GitGraph`, `Orientation`, `Branch`, `Commit`, `CommitType`, `Edge`, and `EdgeKind` values and bounded structural validation.

#### Scenario: Validate a multi-branch GitGraph DAG
- **WHEN** a caller constructs a `GitGraph` with branches, commits, and parent or merge edges
- **THEN** `validate` SHALL succeed without diagnostics

#### Scenario: Reject a commit referencing an unknown branch
- **WHEN** a commit names a branch absent from `GitGraph.branches`
- **THEN** `validate` SHALL return a diagnostic identifying the missing branch
