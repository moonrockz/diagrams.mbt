# agentflow-model Specification

## Purpose

Represent AI agent workflows independently of syntax with immutable nested flows,
typed semantic steps, external connectors, inert execution metadata and bounded
validation for traversal, projection and rendering.

## ADDED Requirements

### Requirement: Immutable agentflow values

The library SHALL provide immutable ordered flows, steps, connectors, edges,
direction, title, accessibility fields and optional grid specifications. Steps
SHALL distinguish `Input`, `Task`, `Tool`, `Decision`, `RefDoc` and
`Unsupported` roles. Construction SHALL copy mutable input collections and keep
all execution metadata (`model`, `instruction`, `cron`, `protocol`, `url`) as
inert data without executing actions.

#### Scenario: Construct and copy agentflow inputs

- **WHEN** a caller builds an agentflow with nested flows, typed steps and connectors and then mutates the input array
- **THEN** the model retains the original declaration order, typed roles and inert metadata

### Requirement: Bounded validation and cursor observation

Bounded validation SHALL detect duplicate IDs, missing endpoints, flow ownership
cycles and invalid grid placements within explicit limits. The shared
observation package SHALL expose typed enter/leave containment
(`Diagram -> Flow -> Step`, plus `Connector` and `Edge`) with pull `Cursor`,
push `walk`/`fold`, `SkipChildren`/`Stop` controls and revision-owned handles.

#### Scenario: Walk an agentflow with nested flows

- **WHEN** a consumer walks an agentflow containing nested flows, steps, connectors and edges
- **THEN** containment visits each flow and its steps in declaration order without following graph edges into cycles
