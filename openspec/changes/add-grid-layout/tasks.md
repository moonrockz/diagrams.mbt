# Tasks

Epic: diagrams-ij7.

## 1. Pin Mermaid 12.4 grid reference and prove a thin flowchart grid path

Bead: diagrams-ij7.1

- [ ] 1.1 Pin a test-only Mermaid 12.4.x reference harness in `tests/grid-reference/` with provenance, licenses, SHA-256 digests and frozen placement fixtures covering explicit coordinates, partial coordinates, shared cells, nested subgraphs and both placement front-matter forms; verify the check script passes with `--check` and offline portable tests pass without JavaScript.
- [ ] 1.2 Add `moonrockz/diagrams/grid` (`contract` tier in `pkgs/public-api.toml`) with immutable `GridSpec`, `CellPlacement`, alignment, curve, line-hop, `GridPolicy`, `Limits` and bounded `validate`; verify unit tests for immutability, zero/negative coordinate rejection and coordinate-limit exhaustion pass on all four targets.
- [ ] 1.3 Prove a thin end-to-end flowchart path from Mermaid `config.layout: grid` + `A@{ row: 1, column: 1 }` through `moonrockz/diagrams-svg/grid-layout` to standalone SVG; verify resolved cell placement, orthogonal route and legibility checks pass on all four targets with `mise run test`.

## 2. Complete the shared grid layout solver and gap crossings

Bead: diagrams-ij7.2

Depends on: Group 1.

- [ ] 2.1 Complete `moonrockz/diagrams-svg/grid-layout` (`geometry` tier in `pkgs/public-api.toml`) for single-axis pinning, row-major auto-fill (`columns` and `ceil(sqrt(n))`), vertical in-cell stacking, horizontal/vertical cell alignment and iterative recursive sub-grids; verify deterministic geometry tests across all four targets and confirm sparse coordinate limits prevent excess allocation.
- [ ] 2.2 Implement obstacle-aware orthogonal corridor routing in `grid-layout` with minimum marker approach clearance, distributed side attachments and legibility checks in fixed light and dark themes; verify occupied-cell detours, self-loops, parallel edges and work-limit exhaustion diagnostics.
- [ ] 2.3 Add `CrossingMode::Gap` to `moonrockz/diagrams-svg` reusing deterministic crossing ownership and scoped SVG masks, and map `GridSpec.curve` / `GridSpec.line_hops` into effective connector options; verify light/dark adaptive gap rendering, prefix isolation and byte-identical `Bridge`/`Plain` snapshots in `mise run test:svg`.
- [ ] 2.4 Document `moonrockz/diagrams/grid`, `moonrockz/diagrams-svg/grid-layout` and `CrossingMode::Gap` in module READMEs, `docs/guides/connectors.md` and `CHANGELOG.md`; verify `mise run validate:surface` and `mise run check` pass.

## 3. Integrate Grid Layout with Mermaid flowcharts and flowchart rendering

Bead: diagrams-ij7.3

Depends on: Group 2.

- [ ] 3.1 Add bounded shared YAML grid front-matter decoding in `pkgs/diagrams-mermaid/internal/metadata/` and wire `mermaid-flowcharts` conversion to parse `config.layout: grid`, `config.grid.*` and inline `@{ row, column, horizontalAlign, verticalAlign }` metadata with inline precedence; verify canonical printing preserves front matter/inline metadata and invalid keys/values emit diagnostics.
- [ ] 3.2 Extend `moonrockz/diagrams/flowchart` (`Flowchart`, `Node`, `Group`) with optional grid specification and cell placement fields plus bounded validation; verify model copy immutability, unknown-target rejection and unchanged behavior when grid fields are absent.
- [ ] 3.3 Wire `GridPolicy::{Auto, Ignore, Force}` into `SvgRenderer`, `render_flowchart` and `flowchart-layout`, preserving collapsed group boundaries, scene bindings, projection layout overrides and animation catalogs; verify `Auto`/`Ignore`/`Force` parity and byte-identical non-grid flowchart snapshots.
- [ ] 3.4 Add flowchart grid examples to the frozen corpus, acceptance tests and `docs/guides/mermaid-flowcharts.md`; verify `mise run test:flowchart` and `mise run check` pass.

## 4. Integrate Grid Layout with Mermaid state diagrams and state rendering

Bead: diagrams-ij7.4

Depends on: Group 2.

- [ ] 4.1 Wire `mermaid-state-diagrams` conversion to decode `config.layout: grid` and `config.grid.*` front matter (mapping and sequence placement forms) via the shared metadata decoder while keeping non-grid presentation metadata inert; verify canonical printing round-trips and invalid grid diagnostics.
- [ ] 4.2 Extend `moonrockz/diagrams/state` (`StateDiagram`, `State`) with optional grid specification and cell placement fields plus bounded validation; verify model copy immutability, invalid coordinate diagnostics and unchanged non-grid behavior.
- [ ] 4.3 Wire `GridPolicy::{Auto, Ignore, Force}` into `render_state` and `state-layout`, including recursive expanded composite regions, pseudostates, collapsed composites, scene bindings, projection overrides and animation catalogs; verify `Auto`/`Ignore`/`Force` parity and byte-identical non-grid state snapshots.
- [ ] 4.4 Add state grid examples to the frozen corpus, acceptance tests and `docs/guides/mermaid-states.md`; verify `mise run test:state` and `mise run check` pass.

## 5. Expose grid contracts in bindings, surface consumers and gallery

Bead: diagrams-ij7.5

Depends on: Groups 3 and 4.

- [ ] 5.1 Expose `GridPolicy`, `GridSpec` and `CrossingMode::Gap` in `apps/npm/binding.json` (regenerated via `mise run npm:generate`) and `apps/python-native/`; verify parity with native MoonBit using `mise run test:npm`, `mise run test:npm-consumer` and `mise run test:python-native`.
- [ ] 5.2 Add `moonrockz/diagrams/grid` and `moonrockz/diagrams-svg/grid-layout` to the fresh surface consumer checks and add qualified flowchart/state grid examples to the gallery and docs guide `docs/guides/grid-layout.md`; verify `mise run test:surface-consumer`, `mise run gallery -- --check` and `mise run check:site`.
- [ ] 5.3 Run `mise exec -- openspec validate --all --strict`, `mise run format` and `mise run check`; verify all four targets, all existing non-grid snapshots and all new grid scenarios pass without uncommitted `pkg.generated.mbti` drift.

## Workflow follow-up

- Create the beads epic and story IDs after maintainer approval and record each ID on its `Bead:` line before implementation begins.
- Tick completed tasks in each implementing pull request and keep beads open until merge.
- Archive `add-grid-layout` in the pull request that lands the final task group using `mise exec -- openspec archive add-grid-layout --yes`, then run `mise exec -- openspec validate --all --strict`, `mise run format` and `mise run check`.
- After merge, close completed beads with the pull request number and merge commit SHA, close the epic once all child beads are closed, and run `bd dolt pull` and `bd dolt push`.
- Any package version bump or publication requires separate owner approval.
