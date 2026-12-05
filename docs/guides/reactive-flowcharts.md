# Observe, decide and project a flowchart

The first flowchart slice exposes three independent public packages:

| Package | Purpose |
| --- | --- |
| `moonrockz/diagrams/observation` | Typed structural observations, bounded cursors and push callbacks |
| `moonrockz/diagrams/decision` | Consumer-defined commands, events and state; pure decisions and replay |
| `moonrockz/diagrams/projection` | A logical flowchart view with semantic origins, visual keys and node overrides |

`moonrockz/diagrams-svg.render_flowchart_view` renders the public logical view.
The model, observation and decision packages have no renderer or UI dependency.
The complete runnable consumer is
[`tests/surface-consumer/projection.mbt.txt`](../../tests/surface-consumer/projection.mbt.txt).
`mise run test:surface-consumer` compiles it in a fresh module and runs it on
wasm, wasm-gc, JavaScript and native.

## Observe structure

Build `Tree::flowchart(model)`, then use `tree.walk(consume)` or retain a
`tree.cursor()` and call `next(control~)` until it returns `None`. The push API
uses that same cursor. Observations have a typed `Element`, `Enter`/`Leave`
phase, ordinal, parent ordinal, containment path and optional source span.

Children follow model order: lanes, groups, nodes, notes, connections and
regions. Groups are attached to their parent group or lane; nodes and notes to
their last group or lane. Regions contain branches and nested regions.
Connection endpoints and region memberships remain references: a graph loop
does not make traversal loop. Missing parents, ambiguous container IDs and
containment cycles fail tree construction.

Return `SkipChildren` after an enter to prune descendants while still receiving
that element's leave. `Stop` ends immediately without synthetic ancestor leaves.
Controls after a leave have no child-pruning effect. Outcomes are `Completed`,
`Stopped`, or `LimitExceeded`; `Running` describes a live cursor and `Failed`
is also used by the host protocol. Callback exceptions propagate unchanged.
Nested walks own separate cursors.

The default construction limits are 100,000 elements and 1,000,000 parent-walk
steps. The default cursor budget is 200,000 observations, cumulative across
resumes. A `Handle` belongs to its tree: `tree.resolve(handle)` returns `None`
for a different tree. Ordinals alone are not global identities.

## Render failure and recovery

Call `projection.flowchart(model, overrides=[...])` to derive a view. Each
`NodeOverride` selects a node by its array index and optionally supplies a
label, shape or status. Later overrides win independently for each supplied
property. Invalid indexes return an error. The original model is unchanged.

The returned `FlowchartView` exposes `model`, `tree`, and `nodes`. Each visual
node has a key, an origin handle, the projected node and its optional status.
A custom text renderer can map `view.nodes` to `node.key + ": " + node.node.label`.
SVG uses the same view; changed labels and shapes enter layout before painting.
Shapes use the existing flowchart shape vocabulary, such as `diamond`.

`render_flowchart_view(view, theme~, mode~, status_scheme~)` accepts the current
theme as context. `StatusScheme::from_theme(theme)` maps active, selected,
warning and failed to the backend, frontend, cloud and security palette roles.
Supply a custom scheme to choose other dark/light fill, stroke and text colors.
The renderer checks final text contrast and reports `projection/contrast`
warnings. Adaptive SVG defines scoped status variables for both variants;
fixed output uses literal colors.

On an external failure event, derive a new view with `status: Some(Failed)`.
On recovery, derive a fresh view with that override removed and render with
the **current** theme. Removing overrides restores the authored model and its
baseline appearance; it does not restore a cached old color. This first slice
recomputes the whole view. The caller owns state and triggers recomputation.

## Request actions explicitly

Create `Decider::new(initial, decide, evolve)`. `handle(state, command)` runs
`decide(command, state)` once, folds its ordered events through
`evolve(state, event)`, and returns both the events and new state. `replay`
only folds events. This is the `State = State + Event` boundary.

The consumer fixture uses `Activate` to emit `Activated` and `ActionRequested`.
A recording handler outside the decider appends a request to an array. A
separate `Complete` command emits `Completed`. Replay reconstructs the final
state without invoking a handler or deciding again. Observing or rendering a
node does not activate it. Consumers must keep their supplied decide/evolve
functions pure and treat their own state and event values as immutable.

A caller that dispatches requests itself owns deduplication, completion and
failure handling. For a bounded execution session with explicit activation,
correlated completion, a default wait policy and documented effect-delivery
limits, see [Decisions and execution sessions](decisions-and-execution.md).
Later OpenSpec groups add all-family adapters, reactive publication and
composed decorations.

## Verify the examples

| Contract | Executable coverage |
| --- | --- |
| Push/pull parity, pruning, stop, identity, nested walks | `pkgs/diagrams/observation/flowchart_test.mbt` |
| Explicit activation and effect-free replay | `pkgs/diagrams/decision/decision_test.mbt` |
| Execution sessions, dispatch, limits and stop | `pkgs/diagrams/decision/session_test.mbt` |
| Ordered overrides and unchanged source | `pkgs/diagrams/projection/flowchart_test.mbt` |
| Theme recovery, adaptive variables, layout and contrast | `pkgs/diagrams-svg/projection_test.mbt` |
| Public custom renderer and recording handler on four targets | `tests/surface-consumer/projection.mbt.txt` |
| JS/Wasm parity, batches, exceptions and disposal | `apps/npm/tests/projection.test.mjs` |

See the [npm consumer example](../npm/projections.md) and the
[boundary measurements](../../apps/npm/PROJECTION-MEASUREMENTS.md).
