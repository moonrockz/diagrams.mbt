# Proposal

## Why

Mermaid 12 introduced `agentflow` diagrams to describe AI agent workflows with nested `flow` containers, external protocol `connector` declarations, typed semantic step roles (`input`, `task`, `tool`, `decision`, `refdoc`) and rich `@{ ... }` metadata. Adding native AgentFlow support lets consumers parse, inspect via cursor traversal, project reactive state and render standalone themed SVG without executing agent instructions or calling external tools.

## What Changes

- Add `moonrockz/diagrams/agentflow` (`contract` tier) with immutable `AgentFlow`, `Flow`, `Step`, `StepKind`, `Connector`, `Edge`, `EdgeKind`, structured inert metadata, optional `@grid.GridSpec` / `@grid.CellPlacement` and bounded `validate`.
- Add `moonrockz/diagrams-mermaid/agentflow-cst` and `moonrockz/diagrams-mermaid/agentflow-ast` (`syntax` tier), plus internal parser, canonical printer, reference-compatible converter, `AgentFlowLimits` and multi-kind dispatch for `agentflow` and `agentflow-beta`.
- Integrate `AgentFlow` into `render::Diagram`, `observation::Tree` (cursor-based pull, `walk`, `fold`, revision-owned handles), reactive `projection` and `animation::Catalog`.
- Add `moonrockz/diagrams-svg/agentflow-layout` (`geometry` tier) and standalone adaptive/light/dark SVG rendering with day-1 `GridLayout` support, connector crossing modes (`Bridge`/`Gap`/`Plain`), scene bindings and legibility checks.
- Add guide `docs/guides/mermaid-agentflow.md`, frozen fixtures and npm/Python binding coverage.
- **BREAKING**: Add `AgentFlow` cases to `render::Diagram`, `ParsedDiagram`, `DiagramTree`, `observation::Element`, `animation::OccurrenceKind`, `animation::GraphNodeKind`, `animation::EdgeKind` and `svg::NodeBindingKind`.

## Capabilities

### New Capabilities

- `agentflow-model`: Immutable agentflow values for nested flows, typed steps, connectors, sequence/branch/connector edges, inert metadata, grid placement and bounded validation.
- `mermaid-agentflow`: Lossless CST, typed AST, canonical printing, bounded conversion and dispatch for Mermaid `agentflow` and `agentflow-beta`.
- `agentflow-svg-rendering`: Deterministic layered and grid SVG layout, distinct semantic step/connector shapes, scene bindings and legibility checks.

### Modified Capabilities

- None (existing shared contracts remain compatible with additive family integration).

## Out of scope

- Executing LLM prompts, invoking MCP/HTTP connectors, evaluating decision expressions or scheduling cron triggers remain out of scope; all execution metadata stays inert data.
- Adding a runtime JavaScript parser or UI component is out of scope.

## Tracking

Tracked by epic `diagrams-v9h` and stories `diagrams-v9h.1` through `diagrams-v9h.3`.

## Impact

Changes affect `pkgs/diagrams`, `pkgs/diagrams-mermaid`, `pkgs/diagrams-svg`, `pkgs/diagrams-animated`, `pkgs/diagrams-raster`, `pkgs/public-api.toml`, `apps/npm`, `docs/` and `tests/`.
