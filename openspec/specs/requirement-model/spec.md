# requirement-model Specification

## Purpose
Defines the immutable SysML Requirement (`moonrockz/diagrams/requirement`) contract model, requirement and element metadata, traceability relationship kinds, and bounded validation.

## Requirements

### Requirement: Immutable Requirement diagram model
The library SHALL provide `moonrockz/diagrams/requirement` with immutable `RequirementDiagram`, `Requirement`, `RequirementKind`, `RiskLevel`, `VerifyMethod`, `Element`, `Relationship`, and `RelationshipKind` values, optional `@grid.GridSpec` and `CellPlacement` metadata, and bounded validation.

#### Scenario: Validate a requirement diagram
- **WHEN** a caller constructs a `RequirementDiagram` with valid requirements, elements, and relationships
- **THEN** `validate` SHALL succeed without diagnostics

#### Scenario: Reject a dangling relationship endpoint
- **WHEN** a relationship references an unknown requirement or element name
- **THEN** `validate` SHALL return a diagnostic identifying the missing endpoint
