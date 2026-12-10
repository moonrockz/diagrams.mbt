# c4-svg-rendering Specification

## Purpose
Defines deterministic nested-boundary and card SVG layout, observation, projection, animation, and themed rendering for all five Mermaid C4 diagram views.

## Requirements

### Requirement: Deterministic C4 SVG rendering and observation
The library SHALL support `Diagram::C4` in `observation::Tree`, `projection`, `animation`, and `diagrams-svg` (`c4-layout`) with nested boundary boxes, C4 element cards, labelled relationships, and themed SVG output.

#### Scenario: Render C4 diagram to SVG
- **WHEN** `SvgRenderer::render` renders a `Diagram::C4`
- **THEN** it SHALL emit deterministic themed SVG containing boundary boxes, stereotyped element cards, relationship arrows, and scene bindings
