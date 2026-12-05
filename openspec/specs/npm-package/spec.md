# npm-package Specification

## Purpose
Lets JavaScript and TypeScript code read, print, convert and render diagrams
through the same MoonBit implementation as the library, with typed plain-data
values, from two npm packages with one version: `@moonrockz/diagrams`, compiled
to JavaScript, and `@moonrockz/diagrams-wasm`, compiled to WebAssembly.

## Requirements

### Requirement: Package identity and format

The npm package SHALL have the name `@moonrockz/diagrams` and its own version,
independent of the library version. It SHALL contain ES modules and TypeScript
declarations for each entry point. It SHALL have no runtime dependency and no
install script. Its code SHALL run in Node.js and in a browser without network
access and without filesystem access.

#### Scenario: Install in an empty project

- **WHEN** a project with no other dependency installs the packed package and imports `@moonrockz/diagrams/mermaid`
- **THEN** the import succeeds, the install adds no other package and runs no script

#### Scenario: Typed entry point

- **WHEN** a TypeScript project in strict mode imports a function of an entry point
- **THEN** the compiler resolves its parameter types and its result type from the package, and no exported type is `any`

### Requirement: Mermaid operations with library parity

The entry point `@moonrockz/diagrams/mermaid` SHALL read, print, convert and
render Mermaid for each diagram family that the library facade supports. For
equal source text, options and limits, each operation SHALL give the result of
the MoonBit facade: equal SVG text, equal printed text, an equal tree, an equal
model and equal diagnostics in equal order.

#### Scenario: Render from source

- **WHEN** a caller renders a valid Mermaid state diagram
- **THEN** the SVG text is byte-for-byte equal to the SVG text that the MoonBit facade gives for that source

#### Scenario: Read each family

- **WHEN** a caller reads a corpus source of the sequence, flowchart, state, swimlane, ZenUML or architecture family
- **THEN** the result has the lossless tree, the typed tree when the source has no error, and the diagnostics that the MoonBit facade gives

#### Scenario: Convert a typed tree

- **WHEN** a caller converts a typed state tree with caller limits
- **THEN** the result has the state model and the diagnostics that the MoonBit facade gives for that tree and those limits

### Requirement: Plain data values

Each domain value that an operation accepts or returns SHALL be plain data: strings,
numbers, booleans, arrays and objects. An object SHALL have the field names of
its MoonBit type in camel case. A value with alternatives SHALL be an object
with a string `kind` that names the alternative, or a string when no
alternative has data. An absent optional value SHALL have no property.

#### Scenario: Discriminated statement

- **WHEN** a caller reads a state diagram that has a transition
- **THEN** the `kind` property of that statement is an object with `kind` equal to `"Transition"` and the properties `source` and `target`, and TypeScript narrows its type from `kind`

#### Scenario: JSON round trip

- **WHEN** a caller writes a result with `JSON.stringify` and reads it with `JSON.parse`
- **THEN** the value is deeply equal to the result, and an operation accepts it as it accepts the result

### Requirement: Syntax tree edit and print

A caller SHALL be able to construct or change a typed syntax tree as plain data
and give it to a print or convert operation. A typed tree that a read operation
returned, given back without change, SHALL give the output that the MoonBit
facade gives for that tree.

#### Scenario: Change a label and print

- **WHEN** a caller reads a state diagram, replaces the label of one state in the typed tree and prints the tree
- **THEN** the printed text has the new label and is equal to the text that the MoonBit printer gives for the same changed tree

#### Scenario: Unchanged tree

- **WHEN** a caller reads each corpus source without error and prints the typed tree without change
- **THEN** the printed text is equal to the text that the MoonBit facade prints for that source

### Requirement: Input validation at the boundary

An operation SHALL check each value that a caller gives against its declared
type before it uses the value. For a value that does not agree, the operation
SHALL throw an error that names the path of the first incorrect value and the
type that it expected. It SHALL NOT return a partial result and SHALL NOT change
the state of the package.

#### Scenario: Unknown alternative

- **WHEN** a caller prints a typed tree in which one statement has a `kind` that the family does not have
- **THEN** the operation throws an error that names the path of that statement and the permitted alternatives

#### Scenario: Call after an error

- **WHEN** an operation threw a validation error and the caller then calls an operation with correct values
- **THEN** the second call gives the correct result

### Requirement: Diagnostics and positions

An operation SHALL report source errors as diagnostics in its result and SHALL
NOT throw for them. Each diagnostic SHALL have the code, the severity, the
message and the span of the MoonBit diagnostic. A span offset SHALL be an index
into the JavaScript string of the source in UTF-16 code units.

#### Scenario: Malformed source

- **WHEN** a caller reads Mermaid source that has a syntax error
- **THEN** the operation returns a result with no typed tree and with the diagnostics of the MoonBit reader, and it does not throw

#### Scenario: Span of text after a non-BMP character

- **WHEN** the source has an emoji before an incorrect token
- **THEN** `source.slice(span.start.offset, span.end.offset)` is the incorrect token

### Requirement: Caller limits

Each operation that has limits in the MoonBit facade SHALL accept the same
limits as an optional plain object and SHALL use the library defaults for each
limit that the caller does not give. A result that a limit stopped SHALL have
the limit diagnostic of the library.

#### Scenario: Small limit

- **WHEN** a caller reads a state diagram with a state limit of 1 and the source has two states
- **THEN** the diagnostics have the limit code that the MoonBit reader gives for that limit

### Requirement: Binding agrees with the declared surface

The repository SHALL generate the value mapping and the TypeScript declarations
from the interfaces of the declared packages that an entry point maps. A check
SHALL fail when a generated file is not current, when a mapped package has a
public type without a mapping, or when a type has a field type that the mapping
rules do not support.

#### Scenario: New field in a mapped type

- **WHEN** a mapped MoonBit type gets a new public field and the generated files are not written again
- **THEN** the check fails and names the type

#### Scenario: Unsupported field type

- **WHEN** a mapped type gets a field of a 64-bit integer type
- **THEN** the generator fails and names the type and the field, and it writes no lossy mapping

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

### Requirement: Observation and projection entry parity

The entry points `@moonrockz/diagrams/mermaid` and
`@moonrockz/diagrams-wasm/mermaid` SHALL expose equal observation, decision protocol and
projection operations for every Mermaid facade family. Equal data and equivalent
pure consumer policies SHALL give equal event order, controls, identities, views,
SVG and failures. Types SHALL remain equivalent between the packages. Existing
operations and runtime requirements SHALL remain unchanged.

#### Scenario: Flowchart failure and recovery

- **WHEN** both packages walk the same flowchart, apply failure and recovery inputs, and project with equal themes and policies
- **THEN** their observation streams, final views, SVG and diagnostics are deeply equal

### Requirement: Host callback adapter control

Host adapters SHALL drive the shared traversal protocol and apply callback control
before requesting the next observation. Adapters SHALL accept functions separately
from domain values; consumer callbacks SHALL remain host-side and SHALL NOT be
serialized into domain data.
An exception SHALL stop traversal, release session resources and propagate the
original exception. Nested callbacks SHALL use independent sessions. Data-only
operations SHALL remain usable without callbacks.

#### Scenario: Prune before delivery

- **WHEN** a JavaScript callback skips a group
- **THEN** neither package delivers that group's descendant observations and both deliver its leave

#### Scenario: Callback exception

- **WHEN** a callback throws a particular error object
- **THEN** the caller receives that object and no later callback executes

### Requirement: Typed sessions and host action completion

Callback, policy and session adapters SHALL have strict generic TypeScript types
without exported any types. Action handlers SHALL be able to return completion or
a promise of completion; resolved inputs SHALL enter the explicit ordered session
queue. Rendering and traversal calls SHALL remain synchronous after import.
Closed or mismatched sessions SHALL reject subsequent operations consistently.

#### Scenario: Asynchronous action

- **WHEN** a registered handler resolves a promise for an action request
- **THEN** its correlated completion is processed after the current transition without changing synchronous rendering behavior

### Requirement: Fresh consumer qualification of reactive APIs

The packed package SHALL qualify observation, custom decisions, themed projection
and action handling through each installed package in Node.js and a browser. A strict
TypeScript consumer SHALL exercise custom state and event types. Tests SHALL cover
stop, pruning, exceptions, replay without effects and repeated session disposal.

#### Scenario: Independent installed consumer

- **WHEN** the package is installed in an empty project on each supported runtime
- **THEN** the rendering and action examples pass with no access to repository internals
