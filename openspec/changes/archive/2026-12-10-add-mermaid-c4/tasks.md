## 1. Model, CST, AST, printer and converter

Bead: diagrams-scm.1

- [x] 1.1 Create `pkgs/diagrams/c4/` unified immutable model, validation and tests
- [x] 1.2 Create `c4-cst`, `c4-ast`, macro parser, canonical printer and converter for all 5 C4 kinds
- [x] 1.3 Wire all 5 C4 headers into `diagrams-mermaid` dispatch, limits, public API and tests

## 2. Observation, projection, animation and SVG layout

Bead: diagrams-scm.2

- [x] 2.1 Wire `Diagram::C4` into `render`, `observation`, `projection` and `animation`
- [x] 2.2 Create `pkgs/diagrams-svg/c4-layout/` and `pkgs/diagrams-svg/c4.mbt`
- [x] 2.3 Wire `C4` into `diagrams-svg`, `diagrams-animated` and `diagrams-raster`

## 3. Bindings, gallery, docs and qualification

Bead: diagrams-scm.3

- [x] 3.1 Wire `C4` into `apps/npm`, `apps/site/consumer/providers.mbt` and `gallery-expansion-acceptance`
- [x] 3.2 Add `docs/guides/mermaid-c4.md` and verify tests and validation
