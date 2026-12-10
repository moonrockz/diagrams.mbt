---
title: Grid Layout
summary: Deterministic Mermaid 12.4 Grid Layout (layout: grid) across flowcharts, states, agentflows, ER, requirement and C4 diagrams.
---
# Grid Layout

`diagrams.mbt` supports Mermaid 12.4 deterministic Grid Layout (`layout: grid`) across
flowcharts, state diagrams, agentflows, entity-relationship diagrams and requirement
diagrams.

## Public packages

- `moonrockz/diagrams/grid` (`contract` tier): immutable `GridSpec`, `CellPlacement`,
  `HorizontalAlign`, `VerticalAlign`, `GridCurve`, `LineHopMode`, `GridPolicy`, `Limits`
  and bounded `validate`.
- `moonrockz/diagrams-svg/grid-layout` (`geometry` tier): pure deterministic coordinate
  resolution, vertical in-cell stacking, recursive container sub-grids, obstacle-aware
  orthogonal routing and legibility checks.

## Mermaid syntax

Enable Grid Layout in YAML front matter with `config.layout: grid`, and place nodes
either inline (`A@{ row: 1, column: 2 }`) or in `config.grid.placements`:

```mermaid
---
config:
  layout: grid
  grid:
    columns: 2
    curve: rounded
    lineHops: gap
---
flowchart TB
  A@{ row: 1, column: 1 } --> B@{ row: 1, column: 2 }
  B --> C@{ row: 2, column: 2 }
```

## Grid policy and connector crossings

`SvgRenderer`, `render_flowchart` and `render_state` accept `grid_policy`:

- `GridPolicy::Auto` (default): applies Grid Layout when the model carries a typed
  `GridSpec`, and preserves default layout otherwise.
- `GridPolicy::Ignore`: ignores source grid placement and uses the family's default
  layout.
- `GridPolicy::Force(spec)`: applies the caller-supplied `GridSpec`.

`CrossingMode::Gap` separates transverse crossings with a scoped underpass mask cutout
and no bridge arch, matching `config.grid.lineHops: gap`. Existing `Bridge` (default)
and `Plain` modes remain unchanged.
