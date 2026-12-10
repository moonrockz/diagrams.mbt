# Spec Delta

## MODIFIED Requirements

### Requirement: Presentation data remains explicit

The AST and printer SHALL retain classes, styles, callbacks, links, shape
metadata and renderer configuration. Conversion SHALL preserve supported
links, shape values and typed grid layout specifications while reporting
unapplied presentation behavior. Source callbacks, styling and asset URLs SHALL
NOT execute, fetch resources or override caller options. Unknown and
asset-dependent shapes SHALL retain their identity for explicit rendering
diagnostics.

#### Scenario: A callback and an image

- **WHEN** source declares a click callback and a remote image shape
- **THEN** reading and printing retain both, conversion identifies unsupported behavior and no script or network request occurs

## ADDED Requirements

### Requirement: Flowchart grid metadata conversion

When Mermaid flowchart front matter sets `config.layout: grid`, conversion SHALL
parse `config.grid` options (`columns`, `columnGap`, `rowGap`, `curve`,
`edgeCornerRadius`, `lineHops` and `placements`) and inline `@{ row, column,
horizontalAlign, verticalAlign }` node or subgraph metadata into typed flowchart
grid data. Inline metadata SHALL override matching front-matter placements for
the same target, and invalid keys or values SHALL produce diagnostics.

#### Scenario: Front-matter and inline grid placements

- **WHEN** a Mermaid flowchart sets `config.layout: grid`, defines `config.grid.placements` for node `A` and overrides `A` inline with `A@{ row: 1, column: 2 }`
- **THEN** conversion populates the flowchart's typed grid specification with `A` at `(1, 2)` and preserves the front matter and inline metadata during canonical printing
