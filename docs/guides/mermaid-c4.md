---
title: Mermaid C4 Diagrams
summary: Parse, edit, traverse, project and render Mermaid C4Context, C4Container, C4Component, C4Dynamic and C4Deployment diagrams.
---
# Mermaid C4 Diagrams

`diagrams.mbt` supports all five Mermaid C4 diagram types (`C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, and `C4Deployment`) end to end: lossless CST parsing, macro AST, canonical printing, unified `moonrockz/diagrams/c4` model, nested-boundary `observation::Tree` traversal, reactive `projection`, `animation::Catalog`, and themed SVG rendering with layered and `GridLayout` support.

## Example

```mermaid
C4Context
    title System Context for Banking
    Person(customer, "Banking Customer", "Personal banking user")
    Enterprise_Boundary(b0, "Bank") {
        System(banking, "Internet Banking", "Allows customers to view accounts")
        SystemDb(ledger, "Core Ledger", "Stores balances")
    }
    System_Ext(mail, "Email System", "Sends notifications")
    Rel(customer, banking, "Uses", "HTTPS")
    Rel(banking, ledger, "Reads/Writes", "gRPC")
    Rel(banking, mail, "Sends mail", "SMTP")
    UpdateLayoutConfig($c4ShapeInRow="3", $c4BoundaryInRow="1")
```

## Supported Syntax

- **Headers**: `C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, `C4Deployment`.
- **Boundaries**: `Enterprise_Boundary`, `System_Boundary`, `Container_Boundary`, `Boundary`, `Deployment_Node` / `Node` (`_L`, `_R`) with nested `{ ... }` blocks.
- **Elements**: `Person`, `System`, `SystemDb`, `SystemQueue`, `Container`, `ContainerDb`, `ContainerQueue`, `Component`, `ComponentDb`, `ComponentQueue` (plus `_Ext` variants), and standalone `Node` / `Deployment_Node`.
- **Relationships**: `Rel`, `Rel_U`/`_D`/`_L`/`_R`, `Rel_Back`, `BiRel` (`_U`/`_D`/`_L`/`_R`), and `RelIndex`, with automatic sequential numbering in `C4Dynamic`.
- **Arguments & directives**: positional and `$key="value"` named arguments; `UpdateLayoutConfig` captured as `LayoutHint`; `UpdateElementStyle` and `UpdateRelStyle` kept inert for theme consistency.

## Packages

- Model & validation: `moonrockz/diagrams/c4`
- Syntax trees: `moonrockz/diagrams-mermaid/c4-cst`, `moonrockz/diagrams-mermaid/c4-ast`
- Layout & legibility: `moonrockz/diagrams-svg/c4-layout`
- Entry points: `@mermaid.read_diagram`, `@mermaid.to_c4`, `@mermaid.render_svg`, `@svg.render_c4`
