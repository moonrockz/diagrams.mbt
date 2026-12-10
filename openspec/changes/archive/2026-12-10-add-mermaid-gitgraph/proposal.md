## Why

Mermaid `gitGraph` diagrams illustrate Git branch topologies, merges, cherry-picks, tags, and commit types (`NORMAL`, `REVERSE`, `HIGHLIGHT`) in `LR`, `TB`, and `BT` orientations. Unlike static graph declarations, `gitGraph` source is an imperative command stream that mutates a branch/HEAD state machine into a commit DAG. Adding a dedicated model, CST/AST, DAG converter, observation tree, animation catalog, and parallel-rail SVG renderer gives `diagrams.mbt` native GitGraph support.

## What Changes

- Add `moonrockz/diagrams/gitgraph` (`contract` tier) for immutable `GitGraph`, `Orientation::{LR, TB, BT}`, `Branch`, `Commit`, `CommitType::{Normal, Reverse, Highlight}`, `Edge`, and `EdgeKind::{Parent, Merge, CherryPick}` with bounded validation.
- Add `gitgraph-cst` and `gitgraph-ast` (`syntax` tier), lossless parser, canonical printer, and pure bounded Git-DAG converter in `diagrams-mermaid`, plus `dispatch.mbt` support for `gitGraph`.
- Add `Diagram::GitGraph` to `render`, `observation` (`Diagram -> Branch -> Commit`, plus `Edge`), `projection`, `animation`, `diagrams-svg` (`gitgraph-layout` parallel-rail timeline geometry + dedicated themed SVG painter), `diagrams-animated`, `diagrams-raster`, `apps/npm`, and `apps/site`.
- Add `docs/guides/mermaid-gitgraph.md`.

## Capabilities

### New Capabilities

- `gitgraph-model`: Immutable Git commit DAG model with branches, commits, tags, commit types, parent/merge/cherry-pick edges, orientations, and bounded validation.
- `mermaid-gitgraph`: Lossless CST, imperative command AST, canonical printer, and bounded Git-DAG converter for Mermaid `gitGraph`.
- `gitgraph-svg-rendering`: Dedicated parallel-rail timeline layout and themed SVG rendering for `LR`, `TB`, and `BT` GitGraph diagrams with branch rails, commit markers, tag pills, and merge/cherry-pick connectors.

### Modified Capabilities

None.

## Impact

- Public packages added to `pkgs/public-api.toml`: `diagrams/gitgraph`, `diagrams-mermaid/gitgraph-cst`, `diagrams-mermaid/gitgraph-ast`, `diagrams-svg/gitgraph-layout`.
- Exhaustive enum matches on `Diagram`, `ParsedDiagram`, `DiagramTree`, `Element`, and `NodeBindingKind` gain `GitGraph` variants.
