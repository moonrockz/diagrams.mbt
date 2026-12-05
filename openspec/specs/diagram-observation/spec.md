# diagram-observation Specification

## Purpose
Expose diagram structure as ordered observations that rendering, analysis and
execution consumers can use without a dependency on a rendering backend.

## Requirements

### Requirement: Common model observations

The library SHALL expose typed enter and leave observations for all current shared
Diagram variants. Each observation SHALL identify its element, parent, containment
path and optional source location. Containment SHALL use model order and SHALL
not follow graph or reference edges. Typed payloads SHALL retain family semantics.

#### Scenario: Each diagram family

- **WHEN** a consumer walks Sequence, Bpmn, Swimlane, State, Flowchart, Architecture, Regex, Ebnf and DataTree fixtures
- **THEN** it can inspect typed elements and ordered containment without importing a renderer

#### Scenario: Cyclic graph

- **WHEN** a flowchart contains connections A to B and B to A
- **THEN** a containment walk visits each contained element once and terminates

### Requirement: Identity belongs to a revision

Element handles SHALL identify one element in one immutable model revision, even
when source IDs repeat or are absent. Source locations SHALL be absent when not
available. A handle from another revision SHALL produce a distinct mismatch
failure. Repeated walks of the same revision SHALL use equal identities.

#### Scenario: Duplicate labels and IDs

- **WHEN** two elements have equal labels or source IDs
- **THEN** their handles remain distinct and resolve to the correct typed elements

#### Scenario: Revised input

- **WHEN** a handle from revision A is used with revision B
- **THEN** the operation reports mismatch and does not select an element by matching text

### Requirement: Push and pull control parity

Push and pull traversal SHALL agree on order, identity and controls. Continue,
skip-children and stop SHALL take effect before the next observation. Skip SHALL
still emit the matching leave. Stop SHALL emit no later enter or leave. Nested
walks SHALL keep independent control state.

#### Scenario: Skip and stop

- **WHEN** a consumer skips a group and then stops at its next sibling
- **THEN** it receives the group's leave, no group descendants and no observations after the stop

#### Scenario: Nested consumer

- **WHEN** an enter callback runs an independent walk
- **THEN** the outer walk resumes at the same position with unchanged controls

### Requirement: Bounded traversal outcomes

Traversal SHALL distinguish completed, stopped, limit-exceeded and failed outcomes.
Limits SHALL bound depth, visited elements and emitted observations cumulatively
across resumed calls. Valid deep containment within those limits SHALL not depend
on host call-stack depth. Consumer failure SHALL stop delivery immediately.

#### Scenario: Resumed limit

- **WHEN** successive reads together exhaust the observation limit
- **THEN** traversal reports limit-exceeded without resetting the budget per read

#### Scenario: Deep model

- **WHEN** a valid model contains 10,000 nested elements and limits permit them
- **THEN** traversal completes on all four MoonBit targets without call-stack overflow

#### Scenario: Callback failure

- **WHEN** a consumer callback fails
- **THEN** no later callback runs and the host receives that failure

### Requirement: Observations do not imply activation

Structural observations SHALL not activate nodes or request external actions by
default. Activation SHALL require an explicit execution input. Independent
consumers SHALL be able to observe the same revision without one consumer's
visibility policy pruning another consumer's observations.

#### Scenario: Hidden task

- **WHEN** a render policy hides a task while an analysis consumer walks the same model
- **THEN** the analysis still observes that task and no task action runs from walking alone
