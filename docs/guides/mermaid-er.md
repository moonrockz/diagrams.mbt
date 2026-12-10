---
title: Mermaid Entity Relationship Diagrams
summary: Parse, edit, traverse, project and render Mermaid erDiagram schemas with attributes and crow's-foot relationships.
---
# Mermaid Entity Relationship Diagrams

`diagrams.mbt` supports Mermaid `erDiagram` sources end to end: lossless CST parsing, typed AST, canonical printing, immutable `moonrockz/diagrams/er` model, cursor-based `observation::Tree` traversal, reactive `projection`, `animation::Catalog`, and themed SVG rendering with layered and `GridLayout` support.

## Example

```mermaid
erDiagram
    CUSTOMER["Shop Customer"] {
        uuid id PK "Primary key"
        string email UK
    }
    ORDER {
        uuid id PK
        uuid customer_id FK
    }
    CUSTOMER ||--o{ ORDER : places
    ORDER }|..|{ LINE_ITEM : contains
```

## Supported Syntax

- **Header**: `erDiagram` with optional YAML front matter (including `layout: grid`) and `direction TB|BT|LR|RL`.
- **Entities**: bare identifiers, quoted names, `ID["Alias"]` display aliases, inline `@{ row, column }` grid placement, and `{ type name [PK,FK,UK] ["comment"] }` attribute blocks.
- **Relationships**: crow's-foot cardinality pairs (`|o`, `o|`, `||`, `}o`, `o{`, `}|`, `|{`) with identifying (`--`) or non-identifying (`..`) connectors and optional `: label`.
- **Implicit entities**: entities referenced only in relationships are created automatically.

## Packages

- Model & validation: `moonrockz/diagrams/er`
- Syntax trees: `moonrockz/diagrams-mermaid/er-cst`, `moonrockz/diagrams-mermaid/er-ast`
- Layout & legibility: `moonrockz/diagrams-svg/er-layout`
- Entry points: `@mermaid.read_diagram`, `@mermaid.to_er`, `@mermaid.render_svg`, `@svg.render_er`
