## Why

Mermaid Entity Relationship (`erDiagram`) and Requirement (`requirementDiagram`) diagrams model relational schemas and SysML-style engineering traceability. Adding both families with lossless CSTs, typed ASTs, canonical printers, immutable models, cursor-based observation, projection, animation and themed SVG rendering (including `GridLayout` support) closes two major Mermaid coverage gaps.

## What Changes

- Add `moonrockz/diagrams/er` (`contract` tier) for entities, typed attributes (`PK`, `FK`, `UK`), crow's-foot cardinalities, identifying/non-identifying relationships, and optional `@grid.GridSpec` placement.
- Add `moonrockz/diagrams/requirement` (`contract` tier) for SysML requirements (`kind`, `req_id`, `text`, `risk`, `verify_method`), elements (`element_type`, `doc_ref`), typed relationships (`contains`, `copies`, `derives`, `satisfies`, `verifies`, `refines`, `traces`), and optional `@grid.GridSpec` placement.
- Add lossless CST (`er-cst`, `requirement-cst`), typed AST (`er-ast`, `requirement-ast`), parsers, canonical printers, and converters to `diagrams-mermaid`, plus `dispatch.mbt` support for `erDiagram` and `requirementDiagram`.
- Add `Diagram::Er` and `Diagram::Requirement` to `render`, `observation`, `projection`, `animation`, `diagrams-svg` (`er-layout`, `requirement-layout`), `diagrams-animated`, `diagrams-raster`, `apps/npm`, and `apps/site`.
- Add guides `docs/guides/mermaid-er.md` and `docs/guides/mermaid-requirements.md`.

## Capabilities

### New Capabilities

- `er-model`: Immutable Entity Relationship model with entities, attributes, cardinalities, identifying flags, grid metadata, and bounded validation.
- `mermaid-er`: Lossless CST, typed AST, canonical printer, and reference-compatible converter for Mermaid `erDiagram`.
- `er-svg-rendering`: Deterministic layered and grid SVG layout for ER diagrams with compartment entity cards and crow's-foot cardinality annotations.
- `requirement-model`: Immutable Requirement model with requirements, elements, traceability relationships, grid metadata, and bounded validation.
- `mermaid-requirement`: Lossless CST, typed AST, canonical printer, and reference-compatible converter for Mermaid `requirementDiagram`.
- `requirement-svg-rendering`: Deterministic layered and grid SVG layout for Requirement diagrams with stereotyped SysML cards and labelled traceability arrows.

### Modified Capabilities

None.

## Impact

- Public packages added to `pkgs/public-api.toml`: `diagrams/er`, `diagrams/requirement`, `diagrams-mermaid/er-cst`, `diagrams-mermaid/er-ast`, `diagrams-mermaid/requirement-cst`, `diagrams-mermaid/requirement-ast`, `diagrams-svg/er-layout`, `diagrams-svg/requirement-layout`.
- Exhaustive enum matches on `Diagram`, `ParsedDiagram`, `DiagramTree`, `Element`, and `NodeBindingKind` gain `Er` and `Requirement` variants.
