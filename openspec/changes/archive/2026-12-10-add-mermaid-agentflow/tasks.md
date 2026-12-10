# Tasks

Epic: diagrams-v9h.

## 1. Add AgentFlow domain model, observation cursor, projection and animation

Bead: diagrams-v9h.1

- [x] 1.1 Create `moonrockz/diagrams/agentflow` (`contract` tier) with immutable `AgentFlow`, `Flow`, `Step`, `StepKind`, `Connector`, `Edge`, `EdgeKind`, optional `@grid.GridSpec`/`@grid.CellPlacement` and bounded `validate`; verify unit tests pass on all targets.
- [x] 1.2 Integrate `Diagram::AgentFlow` in `render`, `observation` (`AgentFlowElement`, `Tree::agentflow`, `Cursor`, `walk`, `fold`), `projection`, `animation::Catalog::agentflow`, `diagrams-animated` and `diagrams-raster`; verify observation and projection unit tests pass.

## 2. Add Mermaid AgentFlow CST, AST, parser, printer and converter

Bead: diagrams-v9h.2

Depends on: Group 1.

- [x] 2.1 Create `agentflow-cst`, `agentflow-ast` (`syntax` tier) and internal parser, canonical printer, converter and `AgentFlowLimits`; wire `agentflow`/`agentflow-beta` in `dispatch.mbt` and `mermaid.mbt`; verify lossless CST, round-trip printing, grid metadata extraction and error recovery tests pass.

## 3. Add AgentFlow SVG layout, GridLayout support, tests and docs

Bead: diagrams-v9h.3

Depends on: Group 2.

- [x] 3.1 Create `moonrockz/diagrams-svg/agentflow-layout` (`geometry` tier) and `pkgs/diagrams-svg/agentflow.mbt` supporting layered and grid modes under `GridPolicy`, connector styles/crossings, scene bindings and legibility checks; verify SVG tests pass in light, dark and adaptive modes.
- [x] 3.2 Add guide `docs/guides/mermaid-agentflow.md`, update `pkgs/public-api.toml` and `apps/npm`, and verify `mise run validate` and `mise run lint:moonbit` pass.

## Workflow follow-up

- Archive `add-mermaid-agentflow` in the release pull request and close epic `diagrams-v9h` and stories `diagrams-v9h.1`..`diagrams-v9h.3` after merge.
