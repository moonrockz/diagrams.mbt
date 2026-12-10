# Spec Delta

## ADDED Requirements

### Requirement: Grid-laid-out flowchart rendering

When grid layout is active for a flowchart under the caller's grid policy,
rendering SHALL use the shared grid layout engine for top-level nodes and
recursive expanded subgraphs while retaining flowchart shapes, labels, collapsed
group boundaries, scene bindings, legibility checks and connector options.
Non-grid flowcharts SHALL retain identical static SVG bytes.

#### Scenario: Flowchart rendered in grid mode

- **WHEN** a flowchart with explicit row and column placements and a nested subgraph is rendered with default `Auto` grid policy
- **THEN** nodes sit at their resolved grid cells, edges route orthogonally around occupied cells, scene bindings keep model identities and legibility checks pass in light and dark themes

#### Scenario: Non-grid flowchart output stability

- **WHEN** existing flowchart fixtures without a grid specification are rendered with default options
- **THEN** their static SVG bytes remain unchanged on all four targets
