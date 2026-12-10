# Spec Delta

## ADDED Requirements

### Requirement: Grid-laid-out state rendering

When grid layout is active for a state diagram under the caller's grid policy,
rendering SHALL use the shared grid layout engine for top-level states and
recursive expanded composite regions while retaining pseudostate symbols,
descriptions, collapsed composite boundaries, scene bindings, legibility checks
and connector options. Non-grid state diagrams SHALL retain identical static SVG
bytes.

#### Scenario: State diagram rendered in grid mode

- **WHEN** a state diagram with `config.layout: grid` and explicit state placements is rendered with default `Auto` grid policy
- **THEN** states occupy their resolved grid cells, transitions route orthogonally around occupied cells, scene bindings keep model identities and legibility checks pass in light and dark themes

#### Scenario: Non-grid state output stability

- **WHEN** existing state diagram fixtures without a grid specification are rendered with default options
- **THEN** their static SVG bytes remain unchanged on all four targets
