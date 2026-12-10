# gitgraph-svg-rendering Specification

## Purpose
Defines dedicated parallel-rail timeline SVG layout, observation, projection, animation, and themed rendering for `LR`, `TB`, and `BT` GitGraph diagrams.

## Requirements

### Requirement: Parallel-rail GitGraph SVG rendering and observation
The library SHALL support `Diagram::GitGraph` in `observation::Tree`, `projection`, `animation`, and `diagrams-svg` (`gitgraph-layout`) with parallel branch rails, commit type markers, tag badges, and themed SVG output for `LR`, `TB`, and `BT` orientations.

#### Scenario: Render GitGraph in LR, TB and BT orientations
- **WHEN** `SvgRenderer::render` renders a `Diagram::GitGraph`
- **THEN** it SHALL emit deterministic themed SVG containing branch labels, commit nodes, tag pills, merge connectors, and scene bindings
