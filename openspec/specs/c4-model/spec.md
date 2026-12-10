# c4-model Specification

## Purpose
Defines the unified immutable C4 (`moonrockz/diagrams/c4`) architecture model covering Context, Container, Component, Dynamic, and Deployment views with nested boundaries and bounded validation.

## Requirements

### Requirement: Unified immutable C4 model
The library SHALL provide `moonrockz/diagrams/c4` with immutable `C4Diagram`, `C4Kind`, `Boundary`, `Element`, `Relationship`, and `LayoutHint` values covering Context, Container, Component, Dynamic, and Deployment views with bounded validation.

#### Scenario: Validate nested boundaries and relationships
- **WHEN** a caller constructs a `C4Diagram` with nested boundaries, elements, and relationships
- **THEN** `validate` SHALL succeed without diagnostics

#### Scenario: Reject boundary ownership cycles
- **WHEN** two boundaries declare each other as parent
- **THEN** `validate` SHALL return a cycle diagnostic
