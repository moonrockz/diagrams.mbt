# public-api-surface Specification

## Purpose
Define which packages of the published modules a consumer can import, and keep
all other packages internal. A consumer and a language binding can then rely on
a small, declared interface that validation keeps true.

## Requirements

### Requirement: Declared public packages

Each published module SHALL declare its public packages in one tracked
manifest. Each declared package SHALL have one tier: `contract`, `syntax` or
`geometry`. A consumer module SHALL be able to import each declared package on
all four targets. A package that the manifest does not declare SHALL be
internal to its module, and a consumer module SHALL not be able to import it.

#### Scenario: Import a declared package

- **WHEN** a fresh consumer module imports every declared package and builds on wasm, wasm-gc, js and native
- **THEN** each build succeeds without an import of an undeclared package

#### Scenario: Import an internal package

- **WHEN** a fresh consumer module imports a package that the manifest does not declare
- **THEN** the build fails with a visibility error that names the package

### Requirement: Surface validation

Workspace validation SHALL compare the manifest with the library packages. It
SHALL fail when a consumer can import a package that the manifest does not
declare. It SHALL fail when the manifest declares a package that is absent or
internal. Each failure SHALL name the package.

#### Scenario: Undeclared package

- **WHEN** a contributor adds an importable library package without a manifest entry
- **THEN** validation fails and names the undeclared package

#### Scenario: Stale declaration

- **WHEN** the manifest declares a package that was removed or moved to an internal location
- **THEN** validation fails and names the stale entry

### Requirement: Public interfaces name declared packages only

The interface of a declared package SHALL refer only to core packages,
declared packages and declared dependencies. It SHALL not name a type from an
internal package. A consumer can then read each field, call each method and
construct each option of a value that a public operation accepts or returns.

#### Scenario: Interface names an internal type

- **WHEN** a public function of a declared package returns a type that an internal package defines
- **THEN** validation fails and names the declared package and the internal package

#### Scenario: Use a returned value

- **WHEN** a consumer converts a Mermaid state tree with caller-supplied limits and reads the model and the diagnostics of the result
- **THEN** the consumer needs only declared packages to construct the limits and read the result

### Requirement: Operations stay available through declared packages

Each read, print, conversion and render operation that the library offered
through a package that became internal SHALL stay available through a declared
package. For equal inputs and options, the operation SHALL return equal trees,
models, diagnostics, text and SVG bytes on all four targets.

#### Scenario: Mermaid operations through the facade

- **WHEN** the frozen Mermaid corpora for state, flowchart, swimlane, architecture, ZenUML and sequence sources are read, printed and converted through declared packages
- **THEN** each result equals the stored result from before the packages became internal

#### Scenario: Rendering is unchanged

- **WHEN** the renderer snapshots are verified after the packages become internal
- **THEN** each SVG snapshot equals its stored bytes on all four targets

### Requirement: Syntax tree tier

The Mermaid concrete and typed syntax tree packages and the PlantUML document
packages SHALL be declared packages with the tier `syntax`. A caller SHALL be
able to read source into a typed tree, change the tree and print it with
declared packages only.

#### Scenario: Edit and print a tree

- **WHEN** a consumer reads a Mermaid state source, changes a state label in the typed tree and prints the tree
- **THEN** the printed text contains the changed label, and the consumer imported only declared packages

### Requirement: Geometry tier

The layout geometry and the legibility checker of each renderer SHALL be in
declared packages with the tier `geometry`. A caller SHALL be able to compute
geometry for a model and check it against a caller-supplied palette with
declared packages only.

#### Scenario: Check a layout with a caller palette

- **WHEN** a consumer computes the geometry of a state model and checks it against a palette
- **THEN** the checker returns its findings, and the consumer imported only declared packages

### Requirement: Documentation shows declared packages

Each published README and guide SHALL list the declared packages of its module
with their tiers. Each code example in a README or a guide SHALL import
declared packages only.

#### Scenario: Example imports

- **WHEN** the documentation examples are checked
- **THEN** no example names a package that the manifest does not declare
