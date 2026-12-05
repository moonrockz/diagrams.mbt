# Spec Delta

## ADDED Requirements

### Requirement: WebAssembly package with JavaScript parity

The npm package `@moonrockz/diagrams-wasm` SHALL run the same MoonBit code as
`@moonrockz/diagrams`, compiled to WebAssembly with garbage collection. Its entry point
`@moonrockz/diagrams-wasm/mermaid` SHALL export the same functions with the same
TypeScript types as `@moonrockz/diagrams/mermaid`. For equal arguments, each function
SHALL give a result deeply equal to the result of the JavaScript package, or throw a
`DiagramsInputError` with the same path and message.

#### Scenario: Equal results on the corpus

- **WHEN** a caller reads, prints, converts and renders each parity fixture through both packages
- **THEN** each result of `@moonrockz/diagrams-wasm/mermaid` is deeply equal to the result of `@moonrockz/diagrams/mermaid`, and each SVG text is byte-for-byte equal

#### Scenario: Same types

- **WHEN** a TypeScript project in strict mode replaces the import `@moonrockz/diagrams/mermaid` with `@moonrockz/diagrams-wasm/mermaid`
- **THEN** the project compiles without other changes

#### Scenario: Validation error

- **WHEN** a caller prints a typed tree with an unknown `kind` through the WebAssembly package
- **THEN** the function throws a `DiagramsInputError` with the same path and message as the JavaScript package


### Requirement: WebAssembly package identity and format

The package `@moonrockz/diagrams-wasm` SHALL contain ES modules and TypeScript
declarations for each entry point, and SHALL have no runtime dependency and no install
script. Its root entry point SHALL export `version`, `libraryVersion` and
`DiagramsInputError`, as the JavaScript package does. Its code SHALL run without network
access and without filesystem access.

#### Scenario: Install alone

- **WHEN** a project with no other dependency installs the packed WebAssembly package and imports `@moonrockz/diagrams-wasm/mermaid`
- **THEN** the import succeeds, and the install adds no other package and runs no script

#### Scenario: Root entry point

- **WHEN** a module imports `version` and `libraryVersion` from `@moonrockz/diagrams-wasm`
- **THEN** they are the version of the package and the version of the library, equal to those of `@moonrockz/diagrams`

### Requirement: WebAssembly package is ready at import

The WebAssembly package SHALL compile and instantiate its module while the import of
its entry point completes. A caller SHALL NOT call an initialization function, and each
exported function SHALL be synchronous. The package SHALL load its module from its own
files without network access other than the request for the entry point itself.

#### Scenario: First call after import

- **WHEN** a module imports `renderSvg` from `@moonrockz/diagrams-wasm/mermaid` and calls it in its first statement after the import
- **THEN** the call returns the rendered result and does not return a promise

#### Scenario: Offline browser

- **WHEN** a browser page loads the entry point from local files with the network disabled
- **THEN** the import succeeds and a render gives the SVG text

### Requirement: WebAssembly package runtime support

The documentation of the WebAssembly package SHALL state the lowest Node.js version and
the browsers that it supports, and its `engines` field SHALL name that Node.js version.
On a runtime without WebAssembly garbage collection, the JS String Builtins or the
imported string constants, the import of its entry point SHALL fail with an error that
names the missing feature and the package `@moonrockz/diagrams`. The JavaScript package
SHALL keep its own lowest supported versions.

#### Scenario: Runtime without WebAssembly garbage collection

- **WHEN** Node.js 20 imports `@moonrockz/diagrams-wasm/mermaid`
- **THEN** the import fails with an error that names WebAssembly garbage collection and the package `@moonrockz/diagrams`

#### Scenario: Runtime without imported string constants

- **WHEN** Node.js 22 imports `@moonrockz/diagrams-wasm/mermaid`
- **THEN** the import fails with an error that names the imported string constants and the package `@moonrockz/diagrams`

#### Scenario: JavaScript package on the same runtime

- **WHEN** Node.js 20 imports `@moonrockz/diagrams/mermaid`
- **THEN** the import succeeds and the functions give their results

### Requirement: One version for both packages

The packages `@moonrockz/diagrams` and `@moonrockz/diagrams-wasm` SHALL have the same
version. The validation of the repository SHALL fail when the two versions differ.

#### Scenario: Different versions

- **WHEN** a change sets a version in one package manifest and not in the other
- **THEN** the validation fails and names both versions

## MODIFIED Requirements

### Requirement: Verification before publication

The repository SHALL verify each packed package before publication. For each package,
a fresh project outside the workspace SHALL install only that tarball, run the entry
point scenarios in Node.js on the lowest version that the package supports and on the
pinned version, load the entry point in a browser, and pass a strict TypeScript check.
The verification SHALL fail when a tarball is larger than the declared budget of its
package.

#### Scenario: Fresh consumer

- **WHEN** the fresh-consumer task runs on a clean tree
- **THEN** it builds and packs each package, installs each tarball in its own empty project, runs the scenarios and the type check, and exits with a nonzero code when one fails

#### Scenario: Size budget

- **WHEN** a packed tarball is larger than the declared budget of its package
- **THEN** the verification fails and reports the package, the size and the budget

#### Scenario: WebAssembly package in the fresh consumer

- **WHEN** the fresh-consumer task runs
- **THEN** it runs the scenarios of `@moonrockz/diagrams-wasm/mermaid` on the lowest Node.js version that the package supports and on the pinned version, loads the entry point in the pinned browser, and checks that Node.js 20 and Node.js 22 get the runtime error of the package

### Requirement: Publication through the Release workflow

Each package SHALL be published to the npm registry only by the Release workflow,
after a change of the package version merges to `main`. The workflow SHALL publish only
tarballs that passed the verification, with provenance, and SHALL publish a package only
when the registry does not have its version.

#### Scenario: Version that the registry has

- **WHEN** the Release workflow runs and the registry has the version of each package
- **THEN** the workflow publishes nothing and succeeds

#### Scenario: One package already published

- **WHEN** the Release workflow runs and the registry has the version of one package and not of the other
- **THEN** the workflow publishes only the other package

#### Scenario: Pull request

- **WHEN** a pull request changes the package version
- **THEN** the workflow builds and verifies each package and does not publish
