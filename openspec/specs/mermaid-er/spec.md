# mermaid-er Specification

## Purpose
Defines lossless CST parsing, typed AST representation, canonical printing, and bounded model conversion for Mermaid `erDiagram` sources.

## Requirements

### Requirement: Mermaid erDiagram parsing, printing and conversion
The `diagrams-mermaid` package SHALL provide `er-cst`, `er-ast`, lossless CST parsing, canonical printing, bounded conversion to `ErDiagram`, and `parse_mermaid` dispatch for `erDiagram` headers.

#### Scenario: Parse entities, attributes and crow's-foot relationships
- **WHEN** `parse_mermaid` parses an `erDiagram` with attribute blocks and crow's-foot relationships
- **THEN** it SHALL produce a `ParsedDiagram::Er` preserving entities, keys, cardinalities, identifying flags, and labels

#### Scenario: Lossless CST round-trip
- **WHEN** `parse_er_cst` parses an ER source string
- **THEN** reassembling all CST tokens SHALL equal the original input exactly
