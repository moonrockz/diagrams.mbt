# diagram-decisions Specification

## Purpose
Let consumers evolve explicit state from decisions and events, and use a bounded
execution starter without imposing workflow semantics on diagram structure.

## Requirements

### Requirement: Consumer-owned Decider contracts

Consumers SHALL supply initial state, a pure decision function from command and
state to ordered events, and a pure evolution function from state and event to
state. Commands, events and state SHALL support consumer-defined types. The
library SHALL support folding observations through an explicit command adapter
without requiring rendering decisions or colors.

#### Scenario: Analysis without rendering

- **WHEN** a consumer maps visits to analysis commands and folds its emitted findings
- **THEN** it receives its own analysis state without creating a visual tree

### Requirement: Deterministic evolution and replay

Equal initial state, explicit context, commands and pure consumer functions SHALL
give equal ordered events and final state. Replay SHALL apply events in order
without rerunning decision functions or external actions. Projection and theme
updates SHALL not dispatch actions.

#### Scenario: Replay a completed run

- **WHEN** recorded activation, action-request and completion events are replayed
- **THEN** reconstructed state equals the original state and no handler is invoked

### Requirement: Explicit execution progression

The execution starter SHALL accept explicit activation and completion inputs and
caller-defined progression policies. Its default SHALL wait for caller input.
Structural visits SHALL remain distinct from activation. Guard text, action text,
BPMN gateways and state history SHALL remain data unless a caller policy interprets
them. Session state SHALL remain separate from view state.

#### Scenario: Explicit task activation

- **WHEN** a caller activates a task with a registered action policy
- **THEN** the runner records activation and the policy's action request, then waits for completion input before default progression

#### Scenario: Source contains executable text

- **WHEN** a task label or guard contains code-like text and no interpreter is supplied
- **THEN** the runner does not evaluate that text

### Requirement: Action dispatch boundary

The runner SHALL expose ordered action requests with session-local unique request
identities. A host dispatcher SHALL invoke only explicit caller handlers and feed
correlated success or failure back as input. Missing handlers and handler failures
SHALL have distinct outcomes. No automatic retry or exactly-once guarantee across
host failure SHALL be implied.

#### Scenario: Handler failure

- **WHEN** a handler fails for request R
- **THEN** the dispatcher produces failure input correlated to R and does not silently retry

#### Scenario: Late or duplicate completion

- **WHEN** a completion targets a closed session, another session or an already completed request
- **THEN** it is rejected without another state transition or action request

### Requirement: Bounded isolated sessions

Execution sessions SHALL isolate state and order inputs explicitly. A submitted
input SHALL finish its decision and evolution step before another input is
processed. Limits SHALL bound queued inputs, emitted events and progression steps.
Stopping or exhausting a limit SHALL stop new action dispatch and report a distinct
outcome. Stopping SHALL not claim to undo an action already dispatched.

#### Scenario: Reentrant handler

- **WHEN** a handler submits another input during dispatch
- **THEN** that input is queued after the current transition and cannot interleave its event fold

#### Scenario: Cyclic progression policy

- **WHEN** a caller policy requests repeated activation around a cycle
- **THEN** the configured step limit terminates progression with a limit outcome
