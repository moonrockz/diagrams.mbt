# diagram-projection Specification

## Purpose
Derive inspectable logical views from diagram and consumer state, with theme-aware
rendering defaults and explicit updates that custom renderers can also consume.

## Requirements

### Requirement: Pure public logical views

Projection SHALL be a pure function of diagram revision, application state, view
state, theme and explicit policies. The result SHALL be an immutable public logical
view with typed visual elements and semantic origins. Built-in rendering SHALL use
the same public projection contract available to custom renderers. Projection
SHALL not invoke external actions or change the diagram.

#### Scenario: Independent renderer

- **WHEN** a fresh consumer projects a diagram and implements a renderer for the returned visual elements
- **THEN** it can inspect all required data using declared public packages only

### Requirement: Stable visual identity

Each visual element SHALL have a unique key within its view and a semantic origin
when it represents model content. Keys SHALL be stable for the same model revision
and visual role across state or theme updates. Multiple visuals for one model
node SHALL have distinct keys. Cross-revision continuity SHALL require explicit
identity mapping, not label matching.

#### Scenario: Node decoration

- **WHEN** selection adds an outline and failure adds a badge to the same node
- **THEN** the body retains its key, the outline and badge have distinct keys, and all three identify that node as their origin

### Requirement: Existing theme and authored baseline

Rendering context SHALL expose the current theme, fixed or adaptive mode, the
element's baseline appearance and consumer state. The baseline SHALL retain
existing family colors and supported diagram-authored styling. Optional status
schemes SHALL provide active, selected, warning and failed appearance roles with
separate dark and light values, without redefining element families.

#### Scenario: Database with failure state

- **WHEN** a database node has no failure override
- **THEN** it uses its existing database family and supported authored style
- **AND** a failure override can use the failed role without changing its semantic family

### Requirement: Deterministic partial overrides

Visual policies SHALL emit partial overrides. Unspecified properties SHALL retain
the baseline. Policies SHALL compose in explicit caller order, with later values
winning for the same property. Independent decorations SHALL coexist by distinct
keys. Each projection SHALL derive from current inputs, not the previously
modified appearance.

#### Scenario: Failure and selection

- **WHEN** a failure policy sets fill and a selection policy adds an outline
- **THEN** both changes appear, and unrelated label and shape properties retain their baseline

#### Scenario: Remove an override after a theme change

- **WHEN** a failure override is removed after the theme changes
- **THEN** the node uses its new theme baseline rather than its old cached colors

### Requirement: Adaptive semantic appearance

Semantic appearance references SHALL resolve against the selected theme at render
time. Adaptive SVG SHALL retain both variants and the existing root override
behavior. Fixed SVG SHALL use literal values without adaptive CSS. Consumers
SHALL also be able to supply explicit colors. Final composed appearance SHALL
undergo the relevant contrast checks.

#### Scenario: Adaptive failed node

- **WHEN** an adaptive failed node switches between dark and light
- **THEN** its status colors and label ink use the corresponding variant without rerunning execution decisions

#### Scenario: Low contrast override

- **WHEN** a literal override gives text insufficient contrast against its final background
- **THEN** the renderer reports a contrast finding for that visual element

### Requirement: Explicit reactive update sessions

A projection session SHALL accept explicit replacements of model, application
state, view state, theme or policies and return a new immutable projection with
its input revision. Equal inputs SHALL match fresh full projection. Failed updates
SHALL retain the last successful view and report the failure. Full recomputation
SHALL be permitted. No host DOM or UI framework SHALL be required.

#### Scenario: External task update

- **WHEN** application state changes from running to failed while view state stays selected
- **THEN** the new projection shows failure and selection and matches a fresh projection of those inputs

#### Scenario: Stale selected node

- **WHEN** a new model revision is supplied with view-state handles from an old revision and no mapping
- **THEN** the update reports a mismatch instead of selecting a same-named node

### Requirement: Layout and rendering compatibility

The rendering starter SHALL support all current shared Diagram variants. With no
overrides, existing render operations SHALL retain their output and diagnostics.
Geometry-affecting changes SHALL recalculate affected layout and routes before
output. Static SVG SHALL remain standalone and script-free. Rendering-only hiding
SHALL not prune independent analysis or execution state.

#### Scenario: Larger label and collapsed group

- **WHEN** a view policy enlarges a label or collapses a group
- **THEN** layout, connector routes and relevant geometry checks use the resulting visual structure

#### Scenario: Legacy corpus

- **WHEN** existing fixtures render with no new policies and equal themes and options
- **THEN** existing SVG bytes and diagnostics remain equal on all four targets
