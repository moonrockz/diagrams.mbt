---
title: Mermaid GitGraph Diagrams
summary: Parse, edit, traverse, project and render Mermaid gitGraph commit histories with parallel branch rails in LR, TB and BT orientations.
---
# Mermaid GitGraph Diagrams

`diagrams.mbt` supports Mermaid `gitGraph` sources end to end: lossless CST parsing, imperative command AST, canonical printing, deterministic Git-DAG conversion into `moonrockz/diagrams/gitgraph`, cursor-based `observation::Tree` traversal (`Diagram -> Branch -> Commit`, plus `Edge`), reactive `projection`, `animation::Catalog`, and a dedicated parallel-rail timeline SVG renderer supporting `LR`, `TB`, and `BT` orientations.

## Example

```mermaid
gitGraph LR:
    commit id: "init" tag: "v0.1"
    branch develop order: 1
    commit id: "feat-1" type: HIGHLIGHT
    commit id: "fix-1" type: REVERSE
    checkout main
    commit id: "hotfix"
    merge develop id: "release" tag: "v1.0"
    cherry-pick id: "feat-1" tag: "backport"
```

## Supported Syntax

- **Header**: `gitGraph`, `gitGraph LR:`, `gitGraph TB:`, `gitGraph BT:`.
- **Commands**: `commit`, `branch`, `checkout` / `switch`, `merge`, and `cherry-pick`.
- **Commit options**: `id: "..."`, `type: NORMAL | REVERSE | HIGHLIGHT`, `tag: "..."`.
- **Branch options**: `order: <int>`.

## Packages

- Model & validation: `moonrockz/diagrams/gitgraph`
- Syntax trees: `moonrockz/diagrams-mermaid/gitgraph-cst`, `moonrockz/diagrams-mermaid/gitgraph-ast`
- Layout & legibility: `moonrockz/diagrams-svg/gitgraph-layout`
- Entry points: `@mermaid.read_diagram`, `@mermaid.to_gitgraph`, `@mermaid.render_svg`, `@svg.render_gitgraph`
