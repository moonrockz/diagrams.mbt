# Spec Delta

## MODIFIED Requirements

### Requirement: Shared connector style options

The SVG renderer SHALL provide typed elbow, rounded-elbow and smooth-curve
options. An omitted style SHALL retain the diagram family's natural style.
Crossing bridges SHALL be enabled by default, with explicit plain-crossing and
gap-crossing options. Options SHALL apply to visible connectors in every
supported diagram kind, subject to the supplied-geometry policy, without
changing source models.

#### Scenario: Select each line style

- **WHEN** the same automatically laid out graph is rendered in all three explicit styles
- **THEN** elbow paths have sharp turns, rounded elbows have curved corners, and smooth curves have continuous tangent directions at their internal joins
- **AND** connection identities, semantic endpoints, labels and arrowhead meanings remain equal

#### Scenario: Omit connector options

- **WHEN** an automatic diagram with an unrelated line crossing is rendered without connector options
- **THEN** it uses its family's natural line style and shows a crossing bridge

#### Scenario: Disable bridges

- **WHEN** the same diagram is rendered with plain crossings
- **THEN** its crossings have no bridges, gaps or underpass masks and its graph remains unchanged

#### Scenario: Select gap crossings

- **WHEN** the same diagram is rendered with gap crossings
- **THEN** its transverse interior crossings separate the underpass with a clear gap without adding rounded-arch hops and its graph remains unchanged

## ADDED Requirements

### Requirement: Visible crossing gaps

Gap mode SHALL separate transverse interior crossings between unrelated visible
connections with a clean visual gap on the underpass path and no bridge arch on
the overpass path. Crossing ownership SHALL match bridge mode's deterministic
connection order and SHALL preserve colors, dash styles, identities and theme
adaptation without background-colored patches.

#### Scenario: Two unrelated connections cross in gap mode

- **WHEN** two independently identified connections cross in their interiors with gap crossing mode enabled
- **THEN** the overpass continues unbroken, the underpass carries a local scoped gap mask and changing theme reveals no solid background patch
