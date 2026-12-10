# mermaid-c4 Specification

## Purpose
Defines lossless CST parsing, macro AST representation, canonical printing, and bounded conversion for Mermaid C4Context, C4Container, C4Component, C4Dynamic, and C4Deployment sources.

## Requirements

### Requirement: Mermaid C4 parsing, printing and conversion
The `diagrams-mermaid` package SHALL provide `c4-cst`, `c4-ast`, lossless CST parsing, canonical printing, bounded conversion to `C4Diagram`, and `read_diagram` dispatch for `C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, and `C4Deployment`.

#### Scenario: Parse macro calls, named arguments and nested boundaries
- **WHEN** `read_diagram` and `to_c4` parse a C4 diagram with `Boundary`/`Deployment_Node` blocks, positional and `$key="value"` arguments, and `Rel`/`BiRel`/`RelIndex` calls
- **THEN** it SHALL produce a valid `C4Diagram` preserving hierarchy, external flags, technology, descriptions, and layout hints

#### Scenario: Lossless CST round-trip
- **WHEN** `read_diagram` parses any C4 source string
- **THEN** `DiagramTree::text` SHALL equal the original input exactly
