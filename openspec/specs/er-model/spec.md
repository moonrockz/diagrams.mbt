# er-model Specification

## Purpose
Defines the immutable Entity Relationship (`moonrockz/diagrams/er`) contract model, attribute key types, crow's-foot cardinalities, grid placement metadata, and bounded structural validation.

## Requirements

### Requirement: Immutable Entity Relationship model
The library SHALL provide `moonrockz/diagrams/er` with immutable `ErDiagram`, `Entity`, `Attribute`, `KeyKind`, `Cardinality`, and `Relationship` values, optional `@grid.GridSpec` and `CellPlacement` metadata, and bounded validation.

#### Scenario: Validate a complete ER diagram
- **WHEN** a caller constructs an `ErDiagram` with valid entities, attributes, and relationships
- **THEN** `validate` SHALL succeed without diagnostics

#### Scenario: Reject a dangling relationship endpoint
- **WHEN** a relationship references an entity ID not present in the diagram
- **THEN** `validate` SHALL return a diagnostic identifying the missing entity
