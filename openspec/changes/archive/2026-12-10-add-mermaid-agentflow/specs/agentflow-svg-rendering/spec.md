# agentflow-svg-rendering Specification

## Purpose

Lay out agentflow models in layered or grid mode and render readable standalone
adaptive, light and dark SVG with distinct semantic step shapes, connector
bindings, scene identities and legibility checks.

## ADDED Requirements

### Requirement: Deterministic layered and grid agentflow layout

Layout SHALL position nested `flow` containers, typed steps, external
`connector` badges and edges deterministically in all four directions or via the
shared Grid Layout engine under `GridPolicy`. Geometry SHALL pass bounded
legibility checks for overlap, containment, viewport bounds and text contrast.

#### Scenario: Render agentflow in default and grid modes

- **WHEN** an agentflow with a nested flow, decision branches, an MCP connector and grid placements is rendered in light and dark modes
- **THEN** standalone `image/svg+xml` output renders distinct step shapes, dotted connector links and clean orthogonal routes

### Requirement: Agentflow scene bindings and connector parity

Rendered agentflow scenes SHALL bind visible flows, steps, connectors and edges
to stable identities for playback, projection and raster export, honoring
`ConnectorOptions` (`Elbow`, `Rounded`, `Curved`, `Bridge`, `Gap`, `Plain`) and
explicit caller ID prefixes on all four MoonBit targets.

#### Scenario: Inspect agentflow scene and projection

- **WHEN** a consumer opens a reactive projection over an agentflow and highlights an active tool step
- **THEN** the rendered SVG updates that step's status appearance without mutating the source model
