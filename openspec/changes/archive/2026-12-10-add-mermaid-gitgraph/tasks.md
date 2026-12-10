## 1. Model, CST, AST, printer and converter

Bead: diagrams-9k7.1

- [x] 1.1 Create `pkgs/diagrams/gitgraph/` immutable model, validation and tests
- [x] 1.2 Create `gitgraph-cst`, `gitgraph-ast`, parser, printer and pure Git-DAG state-machine converter
- [x] 1.3 Wire `gitGraph` into `diagrams-mermaid` dispatch, limits, public API and tests

## 2. Observation, projection, animation and parallel-rail SVG renderer

Bead: diagrams-9k7.2

- [x] 2.1 Wire `Diagram::GitGraph` into `render`, `observation`, `projection` and `animation`
- [x] 2.2 Create `pkgs/diagrams-svg/gitgraph-layout/` and `pkgs/diagrams-svg/gitgraph.mbt` supporting `LR`, `TB` and `BT`
- [x] 2.3 Wire `GitGraph` into `diagrams-svg`, `diagrams-animated` and `diagrams-raster`

## 3. Bindings, gallery, docs and qualification

Bead: diagrams-9k7.3

- [x] 3.1 Wire `GitGraph` into `apps/npm`, `apps/site/consumer/providers.mbt` and `gallery-expansion-acceptance`
- [x] 3.2 Add `docs/guides/mermaid-gitgraph.md` and verify tests and validation
