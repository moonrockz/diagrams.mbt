# mermaid-requirement Specification

## Purpose
Defines lossless CST parsing, typed AST representation, canonical printing, and bounded model conversion for Mermaid `requirementDiagram` sources.

## Requirements

### Requirement: Mermaid requirementDiagram parsing, printing and conversion
The `diagrams-mermaid` package SHALL provide `requirement-cst`, `requirement-ast`, lossless CST parsing, canonical printing, bounded conversion to `RequirementDiagram`, and `parse_mermaid` dispatch for `requirementDiagram` headers.

#### Scenario: Parse requirements, elements and relationships
- **WHEN** `parse_mermaid` parses a `requirementDiagram` with requirement blocks, element blocks, and forward or reverse relationships
- **THEN** it SHALL produce a `ParsedDiagram::Requirement` with normalized metadata and typed relationship kinds

#### Scenario: Lossless CST round-trip
- **WHEN** `parse_requirement_cst` parses a requirement diagram source string
- **THEN** reassembling all CST tokens SHALL equal the original input exactly
