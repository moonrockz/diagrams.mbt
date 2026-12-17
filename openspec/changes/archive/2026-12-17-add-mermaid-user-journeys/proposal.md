# Proposal

## Why

A maintainer can draw the path from a GitHub issue to a verified fix in Mermaid.
Today diagrams.mbt cannot read that journey, so an editor loses the actors and
scores when it replaces the diagram with a flowchart.

## What Changes

- Read the Moonbase example, inspect each task and its actors, edit a score
  and print a journey that another Mermaid reader can open.
- Accept the same data directly as a typed MoonBit model.
- Draw the path and its scores as accessible, standalone SVG.
- **BREAKING** Extend public diagram variants. Callers that match all cases
  must handle journeys.

## Capabilities

### New Capabilities

- `journey-model` defines an ordered journey and its validation rules.
- `mermaid-journey` reads, edits, prints and converts Mermaid journey syntax.
- `journey-svg-rendering` lays out the model and draws the actors and scores.

### Modified Capabilities

None.

## Tracking

Use the task groups in this change. Add Bead IDs after approval.

## Impact

The change affects `moonrockz/diagrams`, `moonrockz/diagrams-mermaid`,
`moonrockz/diagrams-svg`, their public package manifest, and callers of the
shared diagram types. Keep the library portable across all four targets.
Workflow execution, requirements links, new binding APIs, animation and
automatic satisfaction estimates are outside this change.
