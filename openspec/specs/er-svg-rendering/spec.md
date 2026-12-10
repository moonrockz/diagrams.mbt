# er-svg-rendering Specification

## Purpose
Defines deterministic layered and GridLayout SVG layout, observation, projection, animation, and themed rendering for Entity Relationship diagrams.

## Requirements

### Requirement: Deterministic ER SVG rendering and observation
The library SHALL support `Diagram::Er` in `observation::Tree`, `projection`, `animation`, and `diagrams-svg` (`er-layout`) with compartment entity cards, cardinality annotations, and layered or `GridLayout` positioning under `GridPolicy`.

#### Scenario: Render ER diagram to SVG
- **WHEN** `SvgRenderer::render` renders a `Diagram::Er`
- **THEN** it SHALL emit deterministic SVG containing entity titles, attribute rows, cardinality connectors, and scene bindings
