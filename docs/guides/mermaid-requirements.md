---
title: Mermaid Requirement Diagrams
summary: Parse, edit, traverse, project and render Mermaid requirementDiagram SysML requirements, elements and traceability links.
---
# Mermaid Requirement Diagrams

`diagrams.mbt` supports Mermaid `requirementDiagram` sources end to end: lossless CST parsing, typed AST, canonical printing, immutable `moonrockz/diagrams/requirement` model, cursor-based `observation::Tree` traversal, reactive `projection`, `animation::Catalog`, and themed SVG rendering with layered and `GridLayout` support.

## Example

```mermaid
requirementDiagram
    functionalRequirement auth_req {
        id: 1.1
        text: System shall authenticate users
        risk: high
        verifymethod: test
    }
    element auth_service {
        type: service
        docref: docs/auth.md
    }
    auth_service - satisfies -> auth_req
```

## Supported Syntax

- **Header**: `requirementDiagram` with optional YAML front matter (including `layout: grid`) and `direction TB|BT|LR|RL`.
- **Requirements**: `requirement`, `functionalRequirement`, `interfaceRequirement`, `performanceRequirement`, `physicalRequirement`, and `designConstraint` blocks with `id`, `text`, `risk` (`low`, `medium`, `high`), and `verifymethod` (`analysis`, `inspection`, `test`, `demonstration`).
- **Elements**: `element` blocks with `type` and `docref`.
- **Relationships**: forward (`source - kind -> target`) and reverse (`target <- kind - source`) forms for `contains`, `copies`, `derives`, `satisfies`, `verifies`, `refines`, and `traces`.

## Packages

- Model & validation: `moonrockz/diagrams/requirement`
- Syntax trees: `moonrockz/diagrams-mermaid/requirement-cst`, `moonrockz/diagrams-mermaid/requirement-ast`
- Layout & legibility: `moonrockz/diagrams-svg/requirement-layout`
- Entry points: `@mermaid.read_diagram`, `@mermaid.to_requirement`, `@mermaid.render_svg`, `@svg.render_requirement`
