# mermaid-agentflow Specification

## Purpose

Read, preserve, canonically print and convert Mermaid `agentflow` and
`agentflow-beta` diagrams with lossless source reproduction, UTF-16 diagnostics
and bounded portable execution.

## ADDED Requirements

### Requirement: Native Mermaid agentflow syntax and lossless CST

The reader SHALL accept `agentflow` and `agentflow-beta` headers, directions
(`TB`, `TD`, `BT`, `LR`, `RL`), nested `flow ... end` blocks, `connector`
declarations, bracketed and `@{ shape: ... }` semantic steps, sequence edges
(`-->`), labelled branches (`-- label -->`, `-->|label|`), dotted connector
bindings (`-.-`), YAML front matter and `@{ ... }` metadata. The CST SHALL
reproduce every source code unit including comments, CRLF and malformed lines.

#### Scenario: Lossless source and typed AST

- **WHEN** a Mermaid `agentflow` source with front matter, a `connector`, nested `flow ... end` and `@{ shape, instruction, row, column }` metadata is read
- **THEN** `tree.text()` equals the input and the typed AST retains every declaration, edge kind and metadata entry

### Requirement: Canonical printing and reference-compatible conversion

Canonical printing SHALL derive valid native `agentflow` source from typed AST
values with idempotent bytes across repeated print/read cycles. Conversion SHALL
resolve flow ownership, typed step roles, connector bindings and optional grid
placements under explicit `AgentFlowLimits`, returning diagnostics and no
complete model on errors or limit exhaustion.

#### Scenario: Edit and round-trip an agentflow AST

- **WHEN** a caller edits a step label in the AST, prints, reads and prints again
- **THEN** the updated label survives and both canonical outputs have identical bytes
