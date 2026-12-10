## 1. Domain models, CST, AST, printer and converters

Bead: diagrams-u70.1

- [x] 1.1 Create `pkgs/diagrams/er/` and `pkgs/diagrams/requirement/` contract models with validation and tests
- [x] 1.2 Create `er-cst`, `er-ast`, `requirement-cst`, `requirement-ast` syntax packages and internal parsers, printers and converters
- [x] 1.3 Wire `erDiagram` and `requirementDiagram` into `diagrams-mermaid` dispatch, limits, public API and tests

## 2. Observation, projection, animation and SVG layout

Bead: diagrams-u70.2

- [x] 2.1 Wire `Diagram::Er` and `Diagram::Requirement` into `render`, `observation`, `projection` and `animation`
- [x] 2.2 Create `pkgs/diagrams-svg/er-layout/` and `pkgs/diagrams-svg/requirement-layout/` and SVG writers with `GridPolicy` support
- [x] 2.3 Wire `Er` and `Requirement` into `diagrams-svg`, `diagrams-animated` and `diagrams-raster`

## 3. Bindings, gallery, docs and qualification

Bead: diagrams-u70.3

- [x] 3.1 Wire `Er` and `Requirement` into `apps/npm`, `apps/site/consumer/providers.mbt` and `gallery-expansion-acceptance`
- [x] 3.2 Add `docs/guides/mermaid-er.md` and `docs/guides/mermaid-requirements.md` and verify tests and validation
