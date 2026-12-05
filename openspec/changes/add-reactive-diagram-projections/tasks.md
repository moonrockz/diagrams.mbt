# Tasks

Epic: diagrams-ehg. The owner approved the proposal and implementation on
2026-12-05. The existing tracker is available through the Wasm worktree; use
`bd -C /home/damian/.t3/worktrees/diagrams.mbt/t3-46715173-d20b528685ce3278`
until this worktree has its own connection to the same database.

## 1. Prove a flowchart path through both builds

Bead: diagrams-ehg.1

Depends on: Merged #66 (a0517357528bf84b47a3f7cc812a1c26315fecf0).

- [x] 1.1 Add a thin public flowchart observation and resumable data protocol with host callback glue; verify enter/leave, skip and stop parity on MoonBit and both generated npm builds.
- [x] 1.2 Add minimal pure decision/evolution, logical projection and SVG integration for failure/recovery styling, plus explicit activation and a recording action handler; verify replay makes zero handler calls and recovery restores the current theme.
- [x] 1.3 Exercise a custom consumer through declared APIs, including a custom shape or label that changes layout inputs; verify it needs no private renderer hook.
- [x] 1.4 Measure crossing cost, serialization, projection time and retained memory after disposal on small and large fixtures; record reproducible commands and results beside the examples.
- [x] 1.5 Document the two examples and proposed API in the consumer guide; run them on all four MoonBit targets and both npm builds, then run mise run check.

## 2. Complete observation adapters and lifecycle

Bead: diagrams-ehg.2

Depends on: Group 1.

- [x] 2.1 Add containment adapters for Sequence, Bpmn, Swimlane and State, then Architecture, Regex, Ebnf and DataTree; verify family fixture order, typed payloads and complete identity coverage.
- [x] 2.2 Complete revision checks, duplicate-ID handling, optional locations and cumulative limits; verify cross-revision rejection, 10,000-level containment, cyclic references and resumed budgets.
- [x] 2.3 Complete nested traversal and failure cleanup; verify push/pull agreement and existing BPMN control behavior without changing its public API.
- [x] 2.4 Document each family containment map and outcome; add fresh consumer imports to the public surface tests and run mise run check.

## 3. Complete decisions and execution sessions

Bead: diagrams-ehg.3

Depends on: Group 1; use group 2 identities for family-wide examples.

- [x] 3.1 Complete generic decision composition and ordered evolution with immutable context; verify custom analysis types, deterministic folds and replay without decide calls.
- [x] 3.2 Complete activation, request and completion protocol with caller progression; verify missing handlers, failure, duplicate or foreign completions and independent sessions.
- [x] 3.3 Add bounded queues, reentrant submission and stop handling; verify cyclic progression terminates, late completion is rejected, and stop does not claim to undo dispatched work.
- [x] 3.4 Document the default wait policy and effect-delivery limits with a non-rendering example; test all four targets and run mise run check.

## 4. Complete logical views and reactive sessions

Bead: diagrams-ehg.4

Depends on: Groups 1 and 2.

- [x] 4.1 Complete public logical and resolved scene values, semantic origins and unique visual keys; verify custom renderer inspection, duplicate-key failure and key stability across theme and state updates.
- [x] 4.2 Implement explicit input replacement and atomic projection publication; verify fresh/full equivalence, stale handles and retention of the last successful view after failure.
- [x] 4.3 Add semantic projection adapters for every Diagram variant and family layout inputs; verify multiple visuals per element and collapsed-group mappings without changing model data.
- [x] 4.4 Document application versus view state and model revision replacement; verify fresh model-only consumers and run mise run check.

## 5. Integrate themes and rendering policies

Bead: diagrams-ehg.5

Depends on: Group 4.

- [x] 5.1 Add status schemes and immutable render context over existing Theme, Palette, mode and authored baselines; verify database family preservation and dark/light status variants.
- [x] 5.2 Implement ordered partial overrides, independent decorations and inheritance on removal; verify failure plus selection, conflicting property precedence and theme change before recovery.
- [x] 5.3 Integrate logical views with Sequence, Flowchart, State and Swimlane rendering; verify unchanged default SVG snapshots and geometry updates for altered labels or groups.
- [x] 5.4 Integrate Bpmn, Architecture, Regex, Ebnf and DataTree rendering through the same public contracts; verify all remaining default snapshots and current Scene playback bindings.
- [x] 5.5 Check final composed contrast and geometry in fixed/adaptive output; document override precedence and literal colors, and run mise run check.

## 6. Qualify npm adapters and installed consumers

Bead: diagrams-ehg.6

Depends on: Groups 2, 3 and 5; completed packaging from add-npm-wasm-entry.

- [x] 6.1 Extend binding metadata, generated data codecs and both entry points; verify generated checks and equal results for every Mermaid facade family.
- [x] 6.2 Complete generic host callback and policy adapters, session ownership and disposal; verify strict TypeScript types, original exception propagation, nested sessions and repeated cleanup.
- [x] 6.3 Add asynchronous action handler completion to the explicit host queue; verify reentrant, out-of-order arrival, duplicate and closed-session cases without changing synchronous render calls.
- [x] 6.4 Extend packed Node/browser consumers with rendering and action examples; run mise run test:npm and mise run test:npm-consumer on the entry-point runtime floors and pinned runtimes.
- [x] 6.5 Document imports, callback/data boundaries, runtime support and measurements; preserve package versions and run mise run check.

## 7. Verify integrated contracts and prepare landing

Bead: diagrams-ehg.7

Depends on: Groups 1 through 6.

- [x] 7.1 Run fresh public-surface, existing playback and new projection consumers; verify no private imports, unchanged defaults and cross-target parity with mise run check.
- [x] 7.2 Reconcile requirements against examples and tests, including observation controls, action replay, adaptive status colors and recovery; record the scenario-to-test map in the guide.
- [x] 7.3 Run mise exec -- openspec validate --all --strict and mise run format; verify the final PR includes all completed task checkboxes and the archive described below.

## Workflow follow-up

- Tick tasks in the implementing pull request. Keep each story open until merge.
- Archive this change in the last group's pull request, using
  `mise exec -- openspec archive add-reactive-diagram-projections --yes`.
  Reconcile the npm delta with the already-landed Wasm entry-point requirements.
  Run strict all-spec validation and required checks after archive.
- After each merge, close its stories with the PR and merge SHA. Close the epic
  only when all stories are closed, then run `bd dolt pull` and `bd dolt push`.
- Package publication and version changes need separate owner approval. On
  2026-12-05 the owner approved diagrams 0.7.0 and npm `@moonrockz/diagrams` 0.2.0
  in the landing pull request.
