# Proposal

## Why

Mermaid 12.4 introduced a deterministic Grid Layout engine (`layout: grid`) that lets authors place nodes in explicit rows and columns with obstacle-aware orthogonal routing across flowcharts, state diagrams, agentflows, entity-relationship diagrams and requirement diagrams. Adding shared Grid Layout support now establishes the common placement model, orthogonal grid router and Mermaid 12.4 reference baseline before adding AgentFlow, ER and Requirement diagram families.

## What Changes

- Add a format-independent `moonrockz/diagrams/grid` contract package with immutable grid configuration, cell placement, alignment, curve, line-hop and policy types, plus bounded structural validation.
- Add a shared `moonrockz/diagrams-svg/grid-layout` geometry package that computes deterministic row-and-column placement, row-major auto-fill, in-cell vertical stacking, recursive container sub-grids, obstacle-aware orthogonal routing and legibility checks on all four MoonBit targets.
- Add a `Gap` crossing mode to `moonrockz/diagrams-svg` connectors (alongside `Bridge` and `Plain`) so callers and `grid.lineHops: "gap"` can render clean crossing gaps without altering existing default bridge output.
- Add explicit `GridPolicy` (`Auto`, `Ignore`, `Force`) to `SvgRenderer` and SVG convenience entry points. `Auto` honors typed `layout: grid` specifications parsed from source; `Ignore` uses the diagram family's default layout; `Force` applies a caller-supplied grid specification. Non-grid presentation metadata, styling and scripts remain inert.
- Extend `moonrockz/diagrams/flowchart` and `moonrockz/diagrams/state` models with optional typed grid specifications and cell placements, and wire both Mermaid readers and SVG renderers to parse, print, convert, lay out and render `layout: grid` diagrams.
- Add a pinned Mermaid 12.4.x test-only reference corpus for Grid Layout qualification while keeping existing Mermaid 12.2.0 corpora and non-grid SVG snapshots unchanged.
- Expose new grid options and model fields through declared `public-api.toml` packages (`contract` and `geometry` tiers), npm bindings and Python native bindings.
- **BREAKING**: Add `CrossingMode::Gap` to `moonrockz/diagrams-svg`. Callers that exhaustively match `CrossingMode` must add the `Gap` case. Existing `Bridge` and `Plain` outputs and all non-grid static SVG snapshots remain unchanged.

## Capabilities

### New Capabilities

- `grid-layout`: Shared immutable grid placement contract, deterministic row-and-column resolution, recursive sub-grids, obstacle-aware orthogonal grid routing, explicit `GridPolicy` selection, bounded limits and independent Mermaid 12.4.x qualification.

### Modified Capabilities

- `connector-rendering`: Add explicit `Gap` crossing treatment alongside `Bridge` and `Plain` while keeping `Bridge` as the default.
- `flowchart-model`: Retain optional typed grid specifications and per-node/per-group cell placements with bounded validation.
- `flowchart-svg-rendering`: Lay out and render flowcharts with the shared grid layout engine under `GridPolicy` while preserving existing non-grid output and scene bindings.
- `mermaid-flowcharts`: Parse, preserve and convert Mermaid `config.layout: grid`, `config.grid.*` front matter and inline `@{ row, column, horizontalAlign, verticalAlign }` metadata into typed flowchart grid data while keeping other presentation config inert.
- `state-model`: Retain optional typed grid specifications and per-state cell placements with bounded validation.
- `state-svg-rendering`: Lay out and render state diagrams with the shared grid layout engine under `GridPolicy` while preserving existing non-grid output and scene bindings.
- `mermaid-state-diagrams`: Parse, preserve and convert Mermaid `config.layout: grid` and `config.grid.*` front matter into typed state grid data while keeping other presentation config inert.

## Out of scope

- New diagram syntax families (`agentflow`, `erDiagram`, `requirementDiagram`, `gitGraph`, `C4*` and `block-beta`) belong to follow-up changes that build on this foundation.
- Row or column spanning (`rowSpan`, `colSpan`), horizontal in-cell packing, track-level alignment declarations and manual absolute pixel coordinates or manual edge waypoints are out of scope, matching Mermaid 12.4 Grid Layout boundaries.
- Executing source scripts, fetching remote assets or letting arbitrary non-grid front-matter theme/style directives override caller rendering options remain out of scope.
- Adding a runtime JavaScript or ELK layout dependency to library packages is out of scope; upstream Mermaid 12.4.x remains test-only.
- Publishing packages or changing library/npm/PyPI release versions is out of scope and requires separate owner approval.

## Tracking

Beads epic and story IDs will be created after maintainer approval of this proposal and recorded on each task group in `tasks.md`.

## Impact

Changes affect `pkgs/diagrams` (`grid`, `flowchart`, `state`, `observation`, `projection`), `pkgs/diagrams-mermaid` (front-matter metadata parsing and flowchart/state conversion), `pkgs/diagrams-svg` (`grid-layout`, connector crossing `Gap`, `SvgRenderer`, `flowchart-layout`, `state-layout`), `pkgs/public-api.toml`, `apps/npm/`, `apps/python-native/`, `docs/`, `scripts/` and `tests/` (new pinned Mermaid 12.4.x grid corpus and four-target acceptance suites). Existing Mermaid 12.2.0 corpora and default non-grid static SVG snapshots remain stable.
