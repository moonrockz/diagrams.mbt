# Observe, decide and project diagrams

Three public packages work on every shared diagram model:

| Package | Purpose |
| --- | --- |
| `moonrockz/diagrams/observation` | Typed structural observations, revision-owned handles, bounded cursors and push callbacks |
| `moonrockz/diagrams/decision` | Consumer-defined commands, events and state; pure decisions, replay and bounded execution sessions |
| `moonrockz/diagrams/projection` | Logical views with semantic origins, visual keys, ordered overrides and explicit update sessions |

`moonrockz/diagrams-svg` resolves a view against the current theme
(`resolve`, `SvgRenderer::render_view`, `ThemedSession`). The model,
observation, decision and projection packages have no renderer, theme or UI
dependency. The runnable consumers
[`tests/surface-consumer/observation.mbt.txt`](https://github.com/moonrockz/diagrams.mbt/blob/main/tests/surface-consumer/observation.mbt.txt)
and [`tests/surface-consumer/projection.mbt.txt`](https://github.com/moonrockz/diagrams.mbt/blob/main/tests/surface-consumer/projection.mbt.txt)
import only declared packages. `mise run test:surface-consumer` compiles them
in a fresh module and runs them on wasm, wasm-gc, JavaScript and native.

## Observe structure

`Tree::of(diagram)` indexes any `@render.Diagram`; `Tree::flowchart`,
`Tree::sequence`, `Tree::bpmn`, `Tree::swimlane`, `Tree::state`,
`Tree::architecture`, `Tree::regex`, `Tree::ebnf` and `Tree::data_tree` index
one family. Use `tree.walk(consume)`, `tree.fold(initial, step)`, or retain a
`tree.cursor()` and call `next(control~)` until it returns `None`. The push
API is a loop over that same cursor, so push and pull deliver the same
sequence for the same controls.

An `Observation` has a phase (`Enter` or `Leave`), an ordinal, the parent
ordinal, the containment path, a typed `Element` and an optional source span.
`Element` has one variant per family (`Flowchart(FlowchartElement)`,
`Sequence(SequenceElement)`, …); `family()`, `kind_name()` and `id()` read it
without matching. Ordinal 0 is the diagram.

### Containment maps

Children follow model order within each container. Anything that is a
reference rather than ownership — a connection endpoint, a message's
participants, a BPMN `attached_to`, a region membership — stays a reference, so
a graph loop never makes traversal loop.

| Family | Containment |
| --- | --- |
| Flowchart | Lanes, groups, nodes, notes, connections and regions in that order. A group belongs to its parent group, else its lane. A node or note belongs to its last group, else its lane. A region belongs to its parent region and owns its branches. |
| Swimlane | Lanes, groups, nodes and connections in field order. A group belongs to its parent group, else its lane. A node belongs to its innermost group, else its lane. |
| State | Regions without an owner, then transitions. A region belongs to its owning composite state. A state or note belongs to its region. |
| Sequence | A box group, created at the first participant that names it, owns its participants. A frame owns its sections and a section owns its events. Other events belong to the diagram. |
| BPMN | A node belongs to its subprocess, else its innermost lane, else its pool. A self-reference is ignored. Flows belong to the diagram. |
| Architecture | Groups, services, junctions, connections and alignments in field order. A group, service or junction belongs to its parent group. |
| Regex | Pre-order from the root over each node's children, then unreachable nodes. |
| EBNF | Items in model order. A rule owns its body and a node owns its children in pre-order; then unreachable nodes. |
| Data tree | The root node first. An object or array node owns its members in order and a member owns the node its value names; then unreachable nodes and highlights. |

Missing parents, ambiguous container IDs and containment cycles fail tree
construction with a message. In regex, EBNF and data trees the first
reference to a node owns it; repeated and cyclic references are not followed.
Duplicate element IDs keep distinct handles; `tree.find(id)` returns every
ordinal with that ID.

### Outcomes and limits

Return `SkipChildren` after an enter to prune descendants while still receiving
that element's leave. `Stop` ends immediately without synthetic ancestor
leaves. A control after a leave has no pruning effect. Outcomes are
`Completed`, `Stopped`, `LimitExceeded` and `Failed`; `Running` describes a
live cursor. A consumer error stops delivery, marks the cursor `Failed` and
reaches the caller unchanged. Nested walks own separate cursors.

`IndexLimits::new(elements~, depth~, work~)` bounds construction (defaults
100,000 elements, 100,000 levels and 1,000,000 steps). Cursor budgets for
observations (200,000), visits (100,000) and depth are cumulative across
resumed reads. Indexing and traversal are iterative, so 10,000-level
containment does not recurse.

### Identity

A `Handle` belongs to the tree that issued it. `tree.lookup(handle)` returns
`RevisionMismatch` for a handle from another tree, even when the IDs match,
and `tree.resolve(handle)` returns `None`. The optional `revision~` label is
for diagnostics only; identity is the tree. Ordinals are not global
identities.

## Decide

Deciders, composition, observation folds and execution sessions are described
in [Decisions and execution sessions](decisions-and-execution.md).
Observation never implies activation: walking or rendering an element does not
run a command.

## Project a logical view

`Model::new(diagram)` pairs a diagram with its tree. A `View` holds the
model, the layout input, the visuals, a revision and findings. Each element has
a body visual keyed `"<ordinal>/body"` and one visual per decoration keyed
`"<ordinal>/decoration/<key>"`. A visual records its origin handle, role,
element, projected label and shape, appearance, hidden and collapsed state and
`collapsed_into`, the nearest collapsed ancestor. Custom renderers read these
public values; they need no private hook.

`apply_overrides(model, overrides)` derives a view from explicit overrides.
`project(model, state, view_state, policies~)` runs policies over a
`Context { model, state, view }`: `Policy::new` returns overrides for the
whole view and `Policy::each` maps one element at a time. The model is never
changed.

### Override precedence

An `Override` targets a handle and may set a label, shape, status, `fill`,
`stroke`, `ink`, `hidden`, `collapsed` and keyed decorations.

- Overrides apply in caller order; for policies, in registration order and
  then in each policy's order.
- Each property is independent: a later override wins only for the properties
  it sets. Absent properties inherit the earlier value or the authored model.
- A decoration replaces an earlier decoration with the same key and keeps the
  others. Two decorations with the same key in one override are a
  `DuplicateKey` error.
- Removing an override restores the authored model, not a cached appearance.

A `Paint` is `Status(status)`, `Literal(css)` or `Variants(dark~, light~)`. A
status paint follows the theme's status scheme in both variants. A literal is
used as written in both variants; `Variants` gives one color for each. An
unparseable color is reported as `projection/invalid-color` and the baseline is
kept.

Labels, shapes, hiding and collapse reach layout where a family supports them:
flowchart and swimlane (all four; a flowchart node in a region cannot be
hidden), state (labels; collapse of composites), sequence (participant,
message and note labels), BPMN (labels; collapse of expandable subprocesses)
and architecture (labels). Regex, EBNF and data trees accept appearance and
decorations only. An unsupported property produces the warning
`projection/unsupported-override`. Without layout properties the layout input
is the original diagram, so the default render is byte-identical.

### Application state and view state

Application state is what your deciders fold from events: a failure, a running
step, a completed action. View state is presentation-only input that no
decision needs: a selection, a hover, collapsed groups. Both are explicit
inputs to `project` and to `Session`; neither is read from a global.

`Session::new(model, state, view_state, policies~)` publishes revision 1.
`session.update(model?, state?, view?, policies?)` replaces any subset of the
inputs and publishes the next revision atomically: on failure it returns the
error, `session.error()` reports it and `session.view()` keeps the last
successful view. An update gives the same view as a fresh `project` with the
same inputs (`View::equivalent`).

To replace the model, build a new `Model` (a new tree) and pass `model=`.
Handles from the old tree do not resolve in the new one, so policies that
captured old handles fail with `RevisionMismatch` and the last view stays.
Policies should look up handles from `context.model` on each run, for example
with `context.model.tree.find(id)`.

## Render with the current theme

`resolve(view, context=RenderContext::new(theme~, mode~, status~),
policies~)` returns a `ResolvedScene`. For each visual it records the
authored baseline family colors, the colors that the projection sets, and the
composed appearance in both dark and light variants.
`StatusScheme::from_theme(theme)` maps `Active`, `Selected`, `Warning` and
`Failed` to the backend, frontend, cloud and security palette roles; supply a
custom scheme for other colors. Composition order is: baseline, then status,
then explicit paints, then `RenderPolicy` values in order. A database node or
any other authored family keeps its family for properties no override sets.

The renderer checks the contrast of composed text against its fill in both
variants and reports `projection/contrast` below 4.5:1. Adaptive SVG defines
scoped `--projection-N` variables for both variants; fixed output uses literal
colors. `SvgRenderer::render_view(view)` with no overrides returns exactly the
bytes of `render(diagram)` in every mode, with or without an ID prefix.
Decorations draw an outline or a badge around the element's box with
`data-projection-key` set to the visual key.

On an external failure event, update the application state so a policy sets
`status=Failed`. On recovery, update it again; the override disappears and the
render uses the **current** theme's baseline. `ThemedSession` keeps a
projection session and a renderer: changing only the renderer, theme or status
scheme repaints without running projection policies.

## Verify the examples

| Contract | Executable coverage |
| --- | --- |
| Push/pull parity, pruning, stop, identity, nested walks | `pkgs/diagrams/observation/flowchart_test.mbt` |
| Family containment maps and `Tree::of` for every variant | `pkgs/diagrams/observation/family_test.mbt` |
| Duplicate IDs, revisions, 10,000 levels, cumulative budgets, consumer failure, fold | `pkgs/diagrams/observation/limits_test.mbt` |
| BPMN walker parity without API change | `tests/bpmn-acceptance/observation_test.mbt` |
| Explicit activation, composition and effect-free replay | `pkgs/diagrams/decision/decision_test.mbt` |
| Execution sessions, dispatch, limits and stop | `pkgs/diagrams/decision/session_test.mbt` |
| Keys, origins, ordered overrides, sessions, revisions, collapse, hiding, family layout inputs | `pkgs/diagrams/projection/projection_test.mbt` |
| Unchanged defaults, theme recovery, decorations, adaptive status colors, contrast, layout | `pkgs/diagrams-svg/projection_test.mbt` |
| Painter overrides for every other family and Scene playback | `pkgs/diagrams-svg/projection_families_test.mbt` |
| Fresh public consumers on four targets | `tests/surface-consumer/observation.mbt.txt`, `tests/surface-consumer/projection.mbt.txt` |
| Every Mermaid family, both npm builds, policies, batches, exceptions | `apps/npm/tests/projection.test.mjs` |
| Host sessions and asynchronous completion | `apps/npm/tests/decision.test.mjs` |

See the [npm guide](../npm/projections.md) and the
[boundary measurements](https://github.com/moonrockz/diagrams.mbt/blob/main/apps/npm/PROJECTION-MEASUREMENTS.md).
