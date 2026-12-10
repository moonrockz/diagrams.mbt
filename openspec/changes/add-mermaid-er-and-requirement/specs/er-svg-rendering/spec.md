## ADDED Requirements

### Requirement: Deterministic ER SVG rendering and observation
The library SHALL support `Diagram::Er` in `observation::Tree`, `projection`, `animation`, and `diagrams-svg` (`er-layout`) with compartment entity cards, cardinality annotations, and layered or `GridLayout` positioning under `GridPolicy`.

#### Scenario: Render ER diagram to SVG
- **WHEN** `SvgRenderer::render` renders a `Diagram::Er`
- **THEN** it SHALL emit deterministic SVG containing entity titles, attribute rows, cardinality connectors, and scene bindings
