# diagrams.mbt

diagrams.mbt is a MoonBit library for diagrams. It reads Mermaid flowchart, state,
sequence, `swimlane-beta`, `zenuml`, `architecture-beta`, `agentflow`/`agentflow-beta`,
`erDiagram`, `journey`, `requirementDiagram`, `gitGraph`, and C4 (`C4Context`, `C4Container`,
`C4Component`, `C4Dynamic`, `C4Deployment`) diagrams (including Mermaid 12.4
`layout: grid` placement), BPMN XML, and native PlantUML 1.2026.9 state, regex,
EBNF, JSON and YAML blocks. It renders script-free SVG and generates offline HTML
with illustrative playback and bounded structural exploration. Regex and EBNF
railroads can show match and parse evidence that an external engine supplies.
The optional raster module converts generated SVG to PNG/JPEG and source-bound
playback to animated GIF on all four targets. Other PlantUML diagrams, Draw.io
and Graphviz DOT are planned. The library has
no UI framework.

`moonrockz/bpmn` is an independent portable document reader, writer, validator
and reference/traversal module. It retains processes, collaborations,
choreography, conversations, diagram interchange and vendor extensions.
Rendering currently supports processes and collaborations; choreography and
conversation rendering is deferred. Playback describes drawn structure and
explicit scenarios. It does not execute BPMN or simulate tokens.

This project shares the setup, the design principles and the release pipelines of
the other moonrockz projects, such as
[moon-lander](https://github.com/moonrockz/moon-lander).

## Edit a Mermaid user journey

This example uses two steps from [Moonbase’s issue delivery journey](https://github.com/moonrockz/moonbase/blob/main/kb/standards/user-journeys.md).

Import `moonrockz/diagrams-mermaid` as `@mermaid`. The first index selects
the section and the second selects the task. Both start at zero.

```moonbit
test "edit the experience score without changing the original" {
  let source =
    #|journey
    #|    title Deliver an issue
    #|    section Intake
    #|      Track the issue: 5: Maintainer
    #|    section Delivery
    #|      Refine the intent: 3: Maintainer, Engineer
  let read = @mermaid.read_diagram(source)
  guard read.ast is Some(Journey(doc)) else { fail("expected a journey") }
  let edited = doc.with_score(0, 0, 4)
  let text = @mermaid.print_diagram(Journey(edited)).output.unwrap()
  assert_eq(read.tree.text(), source)
  assert_eq(@mermaid.read_diagram(text).ast, Some(Journey(edited)))
  assert_true(@mermaid.render_svg(text).output is Some(_))
}
```

A task takes an integer score from 1 to 5 and an optional list of actors.
The score describes the experience. It does not control workflow execution.
Tasks before the first section form an unnamed group. The source tree retains
comments and line endings. Printing normalizes spacing and line endings.
Inspect `diagnostics` on a failed read, conversion, print or render.

Use `@mermaid.to_journey(doc)` for the portable model. Consumers with exhaustive
matches need the `Journey` case in `DiagramTree`, `ParsedDiagram`, the renderer’s
`Diagram` and the observation tree’s `Element`. Journeys support standalone SVG
and inspection. Animation scenes and layout edits are unsupported.

## Python

The PyPI package [`diagrams.mbt`](https://pypi.org/project/diagrams.mbt/) renders
Mermaid source to SVG in a Python process with the same MoonBit renderer:

```shell
pip install diagrams.mbt
```

```python
import diagrams_mbt
print(diagrams_mbt.render_svg("flowchart TD\n  A --> B\n").output)
```

See the [Python quick start](docs/python/getting-started.md). The package is
experimental (0.0.x).

## JavaScript

The npm package `@moonrockz/diagrams` reads, edits, prints, converts and renders
Mermaid diagrams in JavaScript and TypeScript with the same MoonBit code. Its values
are typed plain data, and it has no dependencies:

```ts
import { renderSvg } from "@moonrockz/diagrams/mermaid";
console.log(renderSvg("flowchart TD\n  A --> B\n").output);
```

See the [JavaScript quick start](docs/npm/getting-started.md). The package is
experimental (0.x).

## Development setup

Install [mise](https://mise.jdx.dev/), then run:

```shell
mise trust
mise install
mise exec -- moon version --all
```

The MoonBit version is pinned in `.config/mise/config.toml`. The binary archive
omits the core library and `moonx`; the postinstall hook of the pin adds them to the
same installation (on Unix with the official installer, on Windows with
`tools/bootstrap-moonbit-windows.ps1`). If the version check fails or `moonx` is
missing after an install that predates the hook, reinstall the pin:

```shell
mise install --force http:moonbit
```

Then install the hooks and check the workspace:

```shell
mise run hooks:install
mise run check
```

Pre-commit checks formatting and compiler warnings. Pre-push runs lint, workspace
validation, and tests. Local tool overrides belong in
`.config/mise/config.local.toml`, which is gitignored.

Work is tracked in [beads](https://github.com/steveyegge/beads) (`bd`).
Requirements and designs are OpenSpec changes in `openspec/`. See
[the contributing guide](CONTRIBUTING.md).

## Tasks

Tasks are MoonBit scripts under `scripts/`, run through `moonx` by mise.

| Command | Purpose |
| --- | --- |
| `mise run check` | Lint, validate, test the library and task scripts, and build |
| `mise run build` | Build `wasm`, `wasm-gc`, `js`, and `native` |
| `mise run test` | Test all four targets |
| `mise run test:bpmn-consumer` | Verify a fresh reader-only BPMN consumer on all four targets |
| `mise run test:plantuml-consumer` | Verify fresh model-only, PlantUML-reader and external trace-provider consumers on all four targets |
| `mise run test:animation` | Qualify offline players, viewport controls and real PNG/JPEG/GIF downloads |
| `mise run test:surface-consumer` | Verify a fresh consumer imports each package of `pkgs/public-api.toml` on all four targets, and no `internal/` package |
| `mise run test:raster-consumer` | Verify a fresh portable raster consumer on all four targets |
| `mise run test:site-consumer` | Qualify the published Telescope consumer at root and next, preserving routes and artifact bytes |
| `mise run swimlane-corpus:reference` | Verify native syntax and semantics against locked test-only Mermaid 12.2.0 |
| `mise run plantuml-corpus:reference` | Refresh the PlantUML 1.2026.9 reference with the pinned test-only JAR and JDK (`-- --check` verifies it) |
| `mise run validate:plantuml-corpus` | Check the PlantUML fixture digests, the reference binding and the portable embedding, without Java |
| `mise run test:svg` | Check standalone SVG and adaptive themes in Chromium |
| `mise run gallery` | Verify the renderer snapshots and write sequence/BPMN/swimlane views, sources and offline players to `_gallery/index.html` |
| `mise run build -- js --release` | Build a selected target in release mode |
| `mise run test -- native` | Test a selected target |
| `mise run format` | Format the workspace |
| `mise run lint` | Check YAML, MoonBit formatting, compiler warnings, and checked-in `pkg.generated.mbti` interfaces |
| `mise run validate` | Check workspace membership and shared versions |
| `mise run validate:surface` | Check the library packages against the declared public packages in `pkgs/public-api.toml` |
| `mise run test:scripts` | Test the build tooling |
| `mise run build:site` | Build the docs site into `_site/` |
| `mise run dev:site` | Build the docs site, serve it at `http://127.0.0.1:4173/diagrams.mbt/` and build it again after a change |
| `mise run check:site` | Check the links of the built `_site/` |
| `mise run test:site` | Test the docs site packages and run the browser smoke test on the built site |
| `mise run python-native:wheels` | Cross-build the Python wheels for Linux, macOS and Windows with zig |
| `mise run test:python-native` | Build the Python extension for this host and test it with CPython 3.12 and 3.15 |
| `mise run npm:generate` | Generate the npm binding, wrapper and types from the interfaces and `apps/npm/binding.json` |
| `mise run test:npm` | Build the npm package, type-check its TypeScript consumer and compare it with the native library |
| `mise run measure:projection` | Measure flowchart observation and projection costs in both npm builds |
| `mise run test:npm-consumer` | Pack the npm package, install it in an empty project and run it on Node.js 20, the pinned Node.js and Chromium |
| `mise run test:native-zig` | Test native code using external `moonrockz/zig-cross@0.5.0` |
| `mise run clean` | Remove build artifacts |
| `mise run openspec:setup` | Refresh OpenSpec skills and commands for the supported agents |

Pass `--jobs=N` after the task separator to limit parallel work in `test` or
`test:native-zig`. Hosted Zig CI uses two jobs and retains the full native suite;
`--diagnostics` adds bounded Linux resource/process observations.

## Layout

- `moon.mod` holds the shared version, currently `0.8.0`.
- `moon.work` lists the workspace members.
- `pkgs/bpmn/` is the independent BPMN document module, with MoonBit core dependencies only.
- `pkgs/diagrams-bpmn/` selects document views and adapts them to the shared BPMN model.
- `pkgs/diagrams-raster/` converts generated SVG and playback to bounded binary images. See [raster export](docs/guides/raster-export.md).
- `apps/raster-browser/` builds the unpublished offline worker adapter for that same library.
- `pkgs/diagrams-animated/` emits standalone HTML over pure motion plans and SVG scenes.
- `pkgs/diagrams/` contains the provisional `moonrockz/diagrams` library, imported
  as `@diagrams`, immutable sequence/BPMN/swimlane/flowchart/state/architecture/agentflow/ER/journey/requirement/GitGraph/C4/grid/regex/EBNF/data-tree models, the trace provider
  contract, observation/decision/projection, motion/exploration and the renderer contract.
- `pkgs/diagrams-mermaid/` reads, prints and converts Mermaid sequence, swimlane, flowchart, state, ZenUML, architecture, AgentFlow, ER, journey, Requirement, GitGraph and C4 diagrams.
- `pkgs/diagrams-plantuml/` reads, prints and converts PlantUML regex, EBNF, JSON, YAML and modern/legacy activity blocks.
- `pkgs/diagrams-svg/` lays out sequence/BPMN/swimlane/flowchart/state/architecture/agentflow/ER/journey/requirement/GitGraph/C4/grid/railroad/data-tree models and writes standalone SVG and scene bindings.
- `pkgs/public-api.toml` declares each library package that a consumer can import. All other
  library packages are under an `internal/` directory. See [the contributing guide](CONTRIBUTING.md#public-packages).
- `tests/` contains the unpublished acceptance suites and frozen Mermaid/BPMN corpora.
- `apps/python-native/` builds the Python package `diagrams.mbt` (import `diagrams_mbt`): a native MoonBit
  library, a CPython adapter and the wheel builder. Its MoonBit module is not published.
- `apps/npm/` builds the npm package `@moonrockz/diagrams`: the binding manifest, the generated
  codec and the package directory. Its MoonBit module is not published.
- `apps/site/` is the unpublished docs site tool `moonrockz/diagrams-site`. It
  builds the static site at `https://moonrockz.github.io/diagrams.mbt/`.
- `docs/` and `site/` hold the content of the docs site.
- `openspec/` holds the requirements (`specs/`) and the changes in progress
  (`changes/`).
- `.beads/` holds the configuration of the beads issue tracker.
- `.config/mise/config.toml` pins the tools and declares tasks.
- `.github/workflows/` holds the CI, release and site workflows. The `ci-ok` job
  is the aggregate check for branch protection.

See [connector paths](docs/guides/connectors.md) for typed line styles, default
bridge hops, marker approaches, supplied BPMN policy and final path inspection.

## Review the integrated output

Run `mise run gallery`, then open `_gallery/index.html`. It includes source XML,
supplied-DI and automatic BPMN views, native swimlanes in all four directions,
fixed dark/light players and all 38 sequence examples. Preview and Source tabs
let you inspect each example in place, copy or download its original syntax,
and return to the same zoom and pan. Theme variants share one source panel.
Model-only examples identify when original syntax is unavailable. After qualification, `mise run gallery -- --existing-output` regenerates
from stored snapshots without compiling. `--check` compares existing artifacts;
`--qualify` runs browser and link checks.
`--site-assets` also refreshes the selected examples used by the docs site.
Run `mise run test:animation` for offline player qualification.

Callers that exhaustively match the public `Diagram` enum must add its `Bpmn`,
`Swimlane`, `Flowchart`, `Regex`, `Ebnf`, `DataTree`, `Architecture`, `State`,
`AgentFlow`, `Er`, `Journey`, `Requirement`, `GitGraph` and `C4` cases. Default bridge hops and marker approaches update affected static SVG bytes;
source identities and model semantics remain stable.
See the tested module guides: [Grid Layout](docs/guides/grid-layout.md),
[Mermaid AgentFlow](docs/guides/mermaid-agentflow.md),
[Mermaid ER](docs/guides/mermaid-er.md),
[Mermaid Requirements](docs/guides/mermaid-requirements.md),
[Mermaid GitGraph](docs/guides/mermaid-gitgraph.md),
[Mermaid C4](docs/guides/mermaid-c4.md),
[BPMN and animation](docs/guides/bpmn-and-animation.md)
and [Mermaid swimlanes](docs/guides/mermaid-swimlanes.md).

## Releases

Release versions are shared across workspace members. Releases run in GitHub
Actions, never from a workstation. See [the contributing guide](CONTRIBUTING.md).

Mermaid `zenuml` keeps nested calls, returns, typed exception sections and the
complete pinned 523-key participant symbol registry. `architecture-beta` keeps
groups, services, junctions, explicit ports, labelled connections and ordered
alignments. Both render to standalone SVG and offline playback without upstream
JavaScript. See [ZenUML](docs/guides/mermaid-zenuml.md),
[architecture](docs/guides/mermaid-architecture.md), and
[symbol attribution](pkgs/diagrams-svg/internal/icons/NOTICE.md). Run
`mise run native-mermaid-corpus:reference -- --check` for independent upstream
qualification and `mise run validate:icons` for the complete asset catalog.

Mermaid `flowchart`/`graph` and PlantUML modern/legacy activity diagrams share
immutable flowchart values, standalone themed SVG, geometry checks and offline
animation. Subgraphs remain ordinary groups; PlantUML responsibility lanes stay
explicit. Playback and routes describe structure and caller-supplied scenarios.
They do not evaluate conditions or execute a workflow. See
[Mermaid flowcharts](docs/guides/mermaid-flowcharts.md),
[PlantUML activities](docs/guides/plantuml-flowcharts.md), and
[flowchart playback](docs/guides/flowcharts-and-animation.md).

Run `mise run flowchart-mermaid-corpus:reference -- --check` and
`mise run activity-corpus:reference -- --check` for independent source and
canonical-output qualification. `mise run test:flowchart` checks stored SVG and
players in Chromium; `mise run test:flowchart-consumer` checks fresh model,
reader and renderer/player consumers on all four targets.

Mermaid `stateDiagram`/`stateDiagram-v2` and PlantUML state blocks share immutable
state values with composite and concurrent regions, typed pseudostates, scoped
history and boundary symbols. Native readers preserve source and print edited
typed values. Rendering provides standalone themed SVG, checked geometry,
connector options and offline finite scenarios with visits and structural
queries. Descriptions, guards, actions and history remain data.

See [state construction and playback](docs/guides/states-and-animation.md),
[Mermaid states](docs/guides/mermaid-states.md) and
[PlantUML states](docs/guides/plantuml-states.md). Run `mise run test:state`,
`mise run test:state-consumer`, `mise run state-mermaid-corpus:reference -- --check`
and `mise run state-plantuml-corpus:reference -- --check` for stored browser,
fresh consumer and independent pinned-reference qualification.
