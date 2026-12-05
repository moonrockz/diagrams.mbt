# Spec Delta

## ADDED Requirements

### Requirement: WebAssembly entry point with JavaScript parity

The entry point `@moonrockz/diagrams/mermaid/wasm` SHALL run the same MoonBit code
as `@moonrockz/diagrams/mermaid`, compiled to WebAssembly with garbage collection.
It SHALL export the same functions with the same TypeScript types. For equal
arguments, each function SHALL give a result deeply equal to the result of the
JavaScript entry point, or throw the same validation error.

#### Scenario: Equal results on the corpus

- **WHEN** a caller reads, prints, converts and renders each parity fixture through both entry points
- **THEN** each result of `@moonrockz/diagrams/mermaid/wasm` is deeply equal to the result of `@moonrockz/diagrams/mermaid`, and each SVG text is byte-for-byte equal

#### Scenario: Same types

- **WHEN** a TypeScript project in strict mode replaces the import `@moonrockz/diagrams/mermaid` with `@moonrockz/diagrams/mermaid/wasm`
- **THEN** the project compiles without other changes

#### Scenario: Validation error

- **WHEN** a caller prints a typed tree with an unknown `kind` through the WebAssembly entry point
- **THEN** the function throws a `DiagramsInputError` with the same path and message as the JavaScript entry point

### Requirement: WebAssembly entry point is ready at import

The WebAssembly entry point SHALL compile and instantiate its module while the
import of the entry point completes. A caller SHALL NOT call an initialization
function, and each exported function SHALL be synchronous. The entry point SHALL
load its module from the package without network access other than the request
for the entry point itself.

#### Scenario: First call after import

- **WHEN** a module imports `renderSvg` from `@moonrockz/diagrams/mermaid/wasm` and calls it in its first statement after the import
- **THEN** the call returns the SVG text and does not return a promise

#### Scenario: Offline browser

- **WHEN** a browser page loads the entry point from local files with the network disabled
- **THEN** the import succeeds and a render gives the SVG text

### Requirement: WebAssembly entry point runtime support

The package documentation SHALL state the lowest Node.js version and the browsers
that the WebAssembly entry point supports. On a runtime without WebAssembly garbage
collection, the JS String Builtins or the imported string constants, the import of
the entry point SHALL fail with an error that names the missing feature and the
JavaScript entry point. The JavaScript entry point SHALL keep its own lowest
supported versions.

#### Scenario: Runtime without WebAssembly garbage collection

- **WHEN** Node.js 20 imports `@moonrockz/diagrams/mermaid/wasm`
- **THEN** the import fails with an error that names WebAssembly garbage collection and the entry point `@moonrockz/diagrams/mermaid`

#### Scenario: Runtime without imported string constants

- **WHEN** Node.js 22 imports `@moonrockz/diagrams/mermaid/wasm`
- **THEN** the import fails with an error that names the imported string constants and the entry point `@moonrockz/diagrams/mermaid`

#### Scenario: JavaScript entry point on the same runtime

- **WHEN** Node.js 20 imports `@moonrockz/diagrams/mermaid` from the same installed package
- **THEN** the import succeeds and the functions give their results

## MODIFIED Requirements

### Requirement: Verification before publication

The repository SHALL verify the packed package before publication. A fresh
project outside the workspace SHALL install the tarball, run the entry point
scenarios in Node.js on the lowest supported version and the pinned version,
load the entry point in a browser, and pass a strict TypeScript check. The
verification SHALL do this for each entry point, on the lowest Node.js version
that the entry point supports. The verification SHALL fail when the tarball is
larger than its declared budget.

#### Scenario: Fresh consumer

- **WHEN** the fresh-consumer task runs on a clean tree
- **THEN** it builds and packs the package, installs the tarball in an empty project, runs the scenarios and the type check, and exits with a nonzero code when one fails

#### Scenario: Size budget

- **WHEN** the packed tarball is larger than the declared budget
- **THEN** the verification fails and reports the size and the budget

#### Scenario: WebAssembly entry point in the fresh consumer

- **WHEN** the fresh-consumer task runs
- **THEN** it runs the scenarios of `@moonrockz/diagrams/mermaid/wasm` on the lowest Node.js version that the entry point supports and on the pinned version, loads the entry point in the pinned browser, and checks that Node.js 20 and Node.js 22 get the runtime error of the entry point
