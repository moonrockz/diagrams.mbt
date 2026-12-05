# npm-package Specification

## Purpose
Lets JavaScript and TypeScript code read, print, convert and render diagrams
through the same MoonBit implementation as the library, from one npm package
with typed plain-data values.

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

The repository SHALL verify the packed package before publication. A fresh
project outside the workspace SHALL install the tarball, run the entry point
scenarios in Node.js on the lowest supported version and the pinned version,
load the entry point in a browser, and pass a strict TypeScript check. The
verification SHALL fail when the tarball is larger than its declared budget.

#### Scenario: Fresh consumer

- **WHEN** the fresh-consumer task runs on a clean tree
- **THEN** it builds and packs the package, installs the tarball in an empty project, runs the scenarios and the type check, and exits with a nonzero code when one fails

#### Scenario: Size budget

- **WHEN** the packed tarball is larger than the declared budget
- **THEN** the verification fails and reports the size and the budget

### Requirement: Publication through the Release workflow

The package SHALL be published to the npm registry only by the Release workflow,
after a change of the package version merges to `main`. The workflow SHALL
publish only a tarball that passed the verification, with provenance, and SHALL
publish nothing when the registry has the version.

#### Scenario: Version that the registry has

- **WHEN** the Release workflow runs and the registry has the package version
- **THEN** the workflow publishes nothing and succeeds

#### Scenario: Pull request

- **WHEN** a pull request changes the package version
- **THEN** the workflow builds and verifies the package and does not publish

### Requirement: Observation and projection entry parity

The JavaScript entry point `@moonrockz/diagrams/mermaid` and the WebAssembly
build of the same facade SHALL expose equal observation, decision protocol and
projection operations for every Mermaid facade family. Equal data and equivalent
pure consumer policies SHALL give equal event order, controls, identities, views,
SVG and failures. Types SHALL remain equivalent between the builds. Existing
operations and runtime requirements SHALL remain unchanged.

#### Scenario: Flowchart failure and recovery

- **WHEN** both builds walk the same flowchart, apply failure and recovery inputs, and project with equal themes and policies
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
- **THEN** neither build delivers that group's descendant observations and both deliver its leave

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
and action handling through its installed entry point in Node.js and a browser.
Repository tests SHALL run the same operations against the WebAssembly build. A strict
TypeScript consumer SHALL exercise custom state and event types. Tests SHALL cover
stop, pruning, exceptions, replay without effects and repeated session disposal.

#### Scenario: Independent installed consumer

- **WHEN** the package is installed in an empty project on each supported runtime
- **THEN** the rendering and action examples pass with no access to repository internals
