# Proposal

## Why

Consumers need to inspect diagrams, make decisions from external events and state,
and change rendering or request actions. Today the BPMN document walker supplies
some of the traversal mechanics, but diagram rendering has no shared observation,
state and projection contract. PR #66 supplies the WebAssembly binding foundation
on which the new npm API must build.

## What Changes

- Add deterministic push and pull observations over all current shared Diagram
  variants, with typed payloads, revision-bound identity and explicit control.
- Add pure Decider composition and ordered event folding. Consumers own their
  command, event and state types. Structural visits and runtime activation differ.
- Add a logical view tree with stable visual keys and semantic origins. A pure
  projection combines diagram, application state, view state, theme and policies.
- Add rendering defaults that use existing themes and diagram-authored styles,
  plus semantic status colors and partial overrides. Custom renderers can consume
  the same public view tree. Existing render calls keep their output by default.
- Add an execution starter with explicit progression and caller-supplied action
  handlers. Replay and projection do not execute actions.
- Add an explicit reactive session that accepts input updates and produces a new
  projection. Full projection is the reference; incremental evaluation is deferred.
- Extend both Mermaid npm entry points with matching data operations and host
  callback adapters. Keep shared domain behavior in MoonBit.

## Capabilities

### New Capabilities

- `diagram-observation`: common model traversal, identity, control and observations.
- `diagram-decisions`: pure decisions, event folding and bounded execution sessions.
- `diagram-projection`: logical views, theme context, visual policy composition and
  explicit reactive updates, including the built-in SVG adapter.

### Modified Capabilities

- `npm-package`: typed host adapters and data operations for observation, decisions
  and projection, with JavaScript and WebAssembly parity.

## Scope and non-goals

The first group proves Mermaid flowchart end to end. Later groups cover Sequence,
Bpmn, Swimlane, State, Flowchart, Architecture, Regex, Ebnf and DataTree shared
models. npm coverage follows the Mermaid facade families; this change does not
add BPMN or PlantUML npm entry points. Existing BPMN document APIs stay available.

Do not add a UI framework, browser DOM runtime, automatic dependency tracking,
incremental scene diff engine, durable event store, distributed scheduler, or
exactly-once external effect guarantee. Do not interpret BPMN tokens, guards,
statechart history or source action text. Do not add Python bindings, new file
formats or publication outside the Release workflow. On 2026-12-05 the owner
approved releasing this change in its landing pull request as diagrams 0.7.0 and
npm `@moonrockz/diagrams` 0.2.0; the merge to `main` publishes through
`release.yml`.

## Tracking

The owner approved the exploration direction and requested this proposal. Owner
requirements and author implementation choices are distinguished in design.html.
Task groups form one epic with one story per group. Implementation starts through
the apply workflow after review. Close stories only after merge; archive this
change in the last task group's pull request.

Epic `diagrams-ehg` tracks the approved change. Stories and dependencies are
recorded in tasks.md. The existing database was located in the Wasm worktree.

## Impact

Extend pkgs/diagrams with public observation, decision and view contracts, and
pkgs/diagrams-svg with theme-aware projection and rendering adapters. Reuse
pkgs/bpmn traversal semantics without making its independent document module
import the renderer. Declare new public packages in pkgs/public-api.toml.

Extend apps/npm/binding.json, scripts/npm-binding.mbtx, the generated wrappers,
types and tests. Callback functions remain host-side; the shared boundary carries
plain data. Add fresh consumer suites under tests, guides and examples for both
rendering and actions. Preserve all existing static render and playback contracts.

Dependency: https://github.com/moonrockz/diagrams.mbt/pull/66 and the owning
add-npm-wasm-entry change. PR #66 merged as
`a0517357528bf84b47a3f7cc812a1c26315fecf0`. It completes the measurement group;
the remaining entry-point packaging work stays owned by add-npm-wasm-entry. The
first group uses the merged build foundation. Packed-consumer qualification
depends on the completed entry-point packaging; do not duplicate the loader or
runtime gates.
