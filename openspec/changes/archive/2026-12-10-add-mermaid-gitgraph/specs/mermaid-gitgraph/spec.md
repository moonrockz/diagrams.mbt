## ADDED Requirements

### Requirement: Mermaid gitGraph parsing, printing and DAG conversion
The `diagrams-mermaid` package SHALL provide `gitgraph-cst`, `gitgraph-ast`, lossless CST parsing, canonical printing, bounded Git-DAG state-machine conversion, and `read_diagram` dispatch for `gitGraph` headers (`LR`, `TB`, `BT`).

#### Scenario: Convert commit, branch, checkout, merge and cherry-pick commands
- **WHEN** `read_diagram` and `to_gitgraph` process a `gitGraph` script with branches, merges, tags, commit types, and cherry-picks
- **THEN** it SHALL produce a valid `GitGraph` DAG preserving branch heads, merge parents, cherry-pick links, and commit metadata

#### Scenario: Lossless CST round-trip
- **WHEN** `read_diagram` parses a `gitGraph` source string
- **THEN** `DiagramTree::text` SHALL equal the original input exactly
