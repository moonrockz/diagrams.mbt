## Why

Mermaid supports all five C4 model views (`C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, and `C4Deployment`) using PlantUML-C4 macro calls, nested `{ ... }` boundaries, `$key="val"` named parameters, and `UpdateLayoutConfig`. Adding a unified C4 model, lossless CST/AST, canonical printer, converter, cursor-based observation tree, animation catalog, and nested-boundary SVG layout completes the requested Mermaid architecture diagram expansion.

## What Changes

- Add `moonrockz/diagrams/c4` (`contract` tier) with unified `C4Diagram`, `C4Kind::{Context, Container, Component, Dynamic, Deployment}`, `Boundary`, `BoundaryKind`, `Element`, `ElementKind`, `Relationship`, `RelationshipKind`, `DirectionHint`, `LayoutHint`, and bounded structural validation.
- Add `c4-cst` and `c4-ast` (`syntax` tier), lossless CST parser, macro AST parser (supporting positional and `$name="val"` args, nested boundaries, `Rel`/`BiRel`/`Rel_U/D/L/R/Back`/`RelIndex`, `UpdateLayoutConfig`, `UpdateElementStyle`, `UpdateRelStyle`), canonical printer, and converter in `diagrams-mermaid`, plus `dispatch.mbt` support for all 5 headers.
- Add `Diagram::C4` to `render`, `observation` (`Diagram -> Boundary -> (Boundary | Element)`, plus `Relationship`), `projection`, `animation`, `diagrams-svg` (`c4-layout` nested boundary & card layout + SVG writer with `GridPolicy` support), `diagrams-animated`, `diagrams-raster`, `apps/npm`, and `apps/site`.
- Add `docs/guides/mermaid-c4.md`.

## Capabilities

### New Capabilities

- `c4-model`: Unified immutable C4 architecture model covering Context, Container, Component, Dynamic, and Deployment views with nested boundaries, external flags, technology/description metadata, and bounded validation.
- `mermaid-c4`: Lossless CST, macro AST, canonical printer, and converter for `C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, and `C4Deployment`.
- `c4-svg-rendering`: Deterministic nested-boundary and card SVG layout, cursor observation, animation, and themed rendering for all five C4 views.

### Modified Capabilities

None.

## Impact

- Public packages added to `pkgs/public-api.toml`: `diagrams/c4`, `diagrams-mermaid/c4-cst`, `diagrams-mermaid/c4-ast`, `diagrams-svg/c4-layout`.
- Exhaustive enum matches on `Diagram`, `ParsedDiagram`, `DiagramTree`, `Element`, and `NodeBindingKind` gain `C4` variants.
