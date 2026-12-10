---
title: Mermaid AgentFlow
summary: Parse, edit, traverse, project and render Mermaid agentflow and agentflow-beta AI workflow diagrams.
---
# Mermaid AgentFlow

`diagrams.mbt` reads, prints, converts, traverses, projects and renders Mermaid
`agentflow` and `agentflow-beta` diagrams natively on all four MoonBit targets.

```mermaid
agentflow TB
  trigger[/"Issue Opened"/]@{ trigger: "webhook" }
  connector github["GitHub"]@{ protocol: "mcp", url: "https://api.example/mcp" }
  flow triage["Triage Agent"]@{ model: "claude-sonnet-4-5" }
    read["Read Issue"]@{ shape: "task" }
    decide{"Bug?"}@{ shape: "decision" }
    label["Apply Label"]@{ shape: "tool" }
    read --> decide
    decide -- yes --> label
    label -.- github
  end
  trigger --> triage
```

## Public packages

- `moonrockz/diagrams/agentflow` (`contract` tier): immutable `AgentFlow`, `Flow`,
  `Step`, `StepKind`, `Connector`, `Edge`, `EdgeKind` and bounded `validate`.
- `moonrockz/diagrams-mermaid/agentflow-cst` and `agentflow-ast` (`syntax` tier):
  lossless source tree and typed statements.
- `moonrockz/diagrams-svg/agentflow-layout` (`geometry` tier): deterministic layered
  and Grid Layout solver with legibility checks.

## Traversal, projection and inert metadata

- `observation::Tree::agentflow` provides `Cursor`, `walk`, `fold` and revision-owned
  handles over containment (`Diagram -> Flow -> Step`, plus `Connector` and `Edge`).
- All execution metadata (`model`, `instruction`, `trigger`, `cron`, `protocol`, `url`)
  stays inert data; the library never invokes models, schedules or external endpoints.
- Supports `config.layout: grid` and inline `@{ row, column }` placements under
  `GridPolicy`.
