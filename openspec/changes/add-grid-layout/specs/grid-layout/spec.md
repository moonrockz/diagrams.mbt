# grid-layout Specification

## Purpose

Provide a format-independent grid placement contract and deterministic
row-and-column layout engine with obstacle-aware orthogonal routing across
supported diagram families.

## ADDED Requirements

### Requirement: Immutable grid specification and placements

The library SHALL provide immutable grid specification and cell placement values
for explicit column counts, row and column gaps, curve modes, corner radii,
crossing treatments and per-element placement coordinates and alignments.
Construction SHALL copy mutable input collections and SHALL NOT depend on syntax
or rendering packages.

#### Scenario: Caller mutates placement inputs

- **WHEN** a caller constructs a grid specification from a mutable placement array and then modifies that array
- **THEN** the grid specification retains its original placements and declaration order

### Requirement: Deterministic coordinate resolution

Grid resolution SHALL place elements with explicit one-based row and column
coordinates in those cells. Elements with one omitted coordinate SHALL fill the
first open position along the constrained axis. Fully unconstrained elements
SHALL fill open cells in row-major declaration order using explicit column count
or balanced square-root columns.

#### Scenario: Mixed explicit and automatic placement

- **WHEN** a container holds two nodes pinned to `(1, 2)` and `(2, 1)` plus three unconstrained nodes without an explicit column count
- **THEN** the pinned nodes occupy `(1, 2)` and `(2, 1)` and the unconstrained nodes fill the remaining open cells deterministically in row-major order

### Requirement: Vertical stacking and recursive sub-grids

Two or more direct siblings assigned to the same row and column SHALL stack
vertically in declaration order inside that cell with readable spacing. Expanded
containers SHALL compute independent recursive sub-grids sized to enclose their
children and heading without altering sibling coordinates in outer grids.

#### Scenario: Shared cell and nested container

- **WHEN** two sibling nodes share `(1, 1)` and a nested container occupies `(1, 2)` with its own internal placements
- **THEN** the two siblings stack vertically in `(1, 1)` in declaration order and the nested container frames its internal sub-grid cleanly in `(1, 2)`

### Requirement: Obstacle-aware orthogonal grid routing

Grid layout SHALL route connections as orthogonal paths between actual endpoint
outlines while avoiding occupied cells, unrelated nodes, container headings and
edge labels. Curve and crossing options SHALL follow the shared connector
contract, including sharp elbows, rounded corners, arc bridges, gaps and plain
crossings.

#### Scenario: Route around an occupied intermediate cell

- **WHEN** a connection joins `(1, 1)` to `(1, 3)` while `(1, 2)` holds an unrelated node
- **THEN** the orthogonal route travels around `(1, 2)` with clear outline approaches and passes legibility checks

### Requirement: Explicit grid layout policy

The shared SVG renderer SHALL accept an explicit grid layout policy with `Auto`,
`Ignore` and `Force` modes, defaulting to `Auto`. `Auto` SHALL use grid layout
only when the diagram model carries a typed grid specification. `Ignore` SHALL
use the family's default layout. `Force` SHALL apply the caller-supplied grid
specification.

#### Scenario: Override source grid policy

- **WHEN** a diagram model with a source grid specification is rendered with `Auto`, `Ignore` and `Force`
- **THEN** `Auto` renders the source grid, `Ignore` matches the family's non-grid layout bytes and `Force` renders the caller-supplied grid

### Requirement: Bounded validation and portable execution

Grid validation, coordinate resolution, routing and legibility checks SHALL obey
explicit cell, coordinate, depth, work, dimension and output limits. Invalid
coordinates, negative or non-finite gaps and exhausted budgets SHALL return
distinct diagnostics with no successful partial geometry or SVG. Results SHALL
be identical on wasm, wasm-gc, js and native.

#### Scenario: Zero or negative coordinate

- **WHEN** a placement specifies row `0` or column `-1`
- **THEN** validation reports an invalid-coordinate diagnostic and rendering returns no SVG

#### Scenario: Excessive coordinate bounds

- **WHEN** a placement specifies a row or column beyond the configured coordinate limit
- **THEN** resolution returns a distinct limit diagnostic before allocating sparse grid tracks

### Requirement: Independently qualified Mermaid 12.4 grid profile

The grid corpus SHALL freeze pinned Mermaid 12.4.x documentation and grid-layout
reference fixtures with provenance, licenses, digests and a feature/refusal
inventory. Expected placement coordinates and accepted configurations SHALL come
from pinned upstream Mermaid independently of MoonBit conversion. Portable tests
SHALL use committed fixtures without JavaScript or network access.

#### Scenario: Grid corpus qualification

- **WHEN** the frozen Mermaid 12.4.x grid fixtures run on all four MoonBit targets
- **THEN** parsed placements, resolved cell coordinates and legibility checks agree with the stored reference fixtures
