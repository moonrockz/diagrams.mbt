# Spec Delta

## MODIFIED Requirements

### Requirement: Plain data values

Each domain value that an operation accepts or returns SHALL be plain data: strings,
numbers, booleans, arrays and objects. An object SHALL have the field names of
its MoonBit type in camel case. A value with alternatives SHALL be an object
with a string `kind` that names the alternative, or a string when no
alternative has data. An absent optional value SHALL have no property. Explicit host callback adapters
SHALL accept functions separately from domain values. Functions SHALL remain in
the host and SHALL NOT be serialized into domain data.

#### Scenario: Discriminated statement

- **WHEN** a caller reads a state diagram that has a transition
- **THEN** the `kind` property of that statement is an object with `kind` equal to `"Transition"` and the properties `source` and `target`, and TypeScript narrows its type from `kind`

#### Scenario: JSON round trip

- **WHEN** a caller writes a result with `JSON.stringify` and reads it with `JSON.parse`
- **THEN** the value is deeply equal to the result, and an operation accepts it as it accepts the result

## ADDED Requirements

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
before requesting the next observation. Consumer callbacks SHALL remain host-side.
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
