# Changelog

## Unreleased

## 0.8.0 - 2026-12-10

Native Mermaid 12.4 Grid Layout and five new full vertical diagram slices:
AgentFlow, Entity Relationship (`erDiagram`), Requirement (`requirementDiagram`),
GitGraph (`gitGraph`), and C4 (`C4Context`, `C4Container`, `C4Component`,
`C4Dynamic`, `C4Deployment`). Each family ships with a lossless CST, typed AST,
canonical printer, immutable contract model, cursor-based `observation::Tree`
traversal, reactive `projection`, `animation::Catalog`, themed SVG layout and
bindings.

- MoonBit workspace modules: `0.8.0`
- npm `@moonrockz/diagrams` and `@moonrockz/diagrams-wasm`: `0.3.0`
- Python `diagrams.mbt`: `0.0.3`

### Added

- **Grid Layout (`layout: grid`)**:
  - `moonrockz/diagrams/grid` (`contract` tier): `GridSpec`, `CellPlacement`,
    `HorizontalAlign`, `VerticalAlign`, `GridCurve`, `LineHopMode`, `GridPolicy`
    (`Auto`, `Ignore`, `Force`), `Limits`, and bounded `validate`.
  - `moonrockz/diagrams-svg/grid-layout` (`geometry` tier): deterministic 4-phase
    placement, vertical cell stacking, iterative recursive sub-grids,
    obstacle-aware orthogonal corridor routing, and legibility checks.
  - `CrossingMode::Gap` in `moonrockz/diagrams-svg` for scoped underpass cutouts
    without bridge arches (`config.grid.lineHops: gap`).
  - Shared bounded YAML front-matter (`config.layout: grid`, `config.grid.*`) and
    inline `@{ row, column, horizontalAlign, verticalAlign }` decoding across
    flowcharts, state diagrams, AgentFlow, ER, Requirement, and C4 diagrams.
  - See [Grid Layout](docs/guides/grid-layout.md).
- **Mermaid AgentFlow (`agentflow` / `agentflow-beta`)**:
  - `moonrockz/diagrams/agentflow`, `moonrockz/diagrams-mermaid/agentflow-cst`,
    `moonrockz/diagrams-mermaid/agentflow-ast`, `moonrockz/diagrams-svg/agentflow-layout`,
    `to_agentflow`, and `render_agentflow`.
  - See [Mermaid AgentFlow](docs/guides/mermaid-agentflow.md).
- **Mermaid Entity Relationship (`erDiagram`)**:
  - `moonrockz/diagrams/er`, `moonrockz/diagrams-mermaid/er-cst`,
    `moonrockz/diagrams-mermaid/er-ast`, `moonrockz/diagrams-svg/er-layout`,
    `to_er`, and `render_er` with crow's-foot cardinality parsing, `PK`/`FK`/`UK`
    attribute blocks, entity aliases, and identifying/non-identifying connectors.
  - See [Mermaid Entity Relationship Diagrams](docs/guides/mermaid-er.md).
- **Mermaid Requirement (`requirementDiagram`)**:
  - `moonrockz/diagrams/requirement`, `moonrockz/diagrams-mermaid/requirement-cst`,
    `moonrockz/diagrams-mermaid/requirement-ast`,
    `moonrockz/diagrams-svg/requirement-layout`, `to_requirement`, and
    `render_requirement` with SysML requirement/element blocks and forward/reverse
    traceability links.
  - See [Mermaid Requirement Diagrams](docs/guides/mermaid-requirements.md).
- **Mermaid GitGraph (`gitGraph`)**:
  - `moonrockz/diagrams/gitgraph`, `moonrockz/diagrams-mermaid/gitgraph-cst`,
    `moonrockz/diagrams-mermaid/gitgraph-ast`,
    `moonrockz/diagrams-svg/gitgraph-layout`, `to_gitgraph`, and `render_gitgraph`
    with a pure Git-DAG converter and dedicated parallel-rail timeline SVG renderer
    for `LR`, `TB`, and `BT` orientations.
  - See [Mermaid GitGraph Diagrams](docs/guides/mermaid-gitgraph.md).
- **Mermaid C4 (`C4Context`, `C4Container`, `C4Component`, `C4Dynamic`, `C4Deployment`)**:
  - `moonrockz/diagrams/c4`, `moonrockz/diagrams-mermaid/c4-cst`,
    `moonrockz/diagrams-mermaid/c4-ast`, `moonrockz/diagrams-svg/c4-layout`,
    `to_c4`, and `render_c4` with macro calls, `$key="val"` named arguments, nested
    boundaries, `UpdateLayoutConfig`, and automatic `C4Dynamic` numbering.
  - See [Mermaid C4 Diagrams](docs/guides/mermaid-c4.md).
- **npm & Python bindings**:
  - `@moonrockz/diagrams` and `@moonrockz/diagrams-wasm` `0.3.0` export
    `toAgentflow`, `toEr`, `toRequirement`, `toGitgraph`, `toC4`, `GridPolicy`,
    and `CrossingMode::Gap`.
  - Python `diagrams.mbt` `0.0.3` renders all new Mermaid diagram families and
    Grid Layout natively via `diagrams_mbt.render_svg`.
- The first npm release of `@moonrockz/diagrams-wasm` was 0.2.0, with the contents of
  `@moonrockz/diagrams` 0.2.0 compiled to WebAssembly from diagrams.mbt 0.7.0.

### Changed

- **Breaking:** Callers exhaustively matching `render::Diagram`,
  `mermaid::ParsedDiagram`, `mermaid::DiagramTree`, `observation::Element`,
  `animation::OccurrenceKind`, `animation::NodeKind`, `animation::EdgeKind`,
  `svg::CrossingMode`, or `svg::NodeBindingKind` must handle the new `AgentFlow`,
  `Er`, `Requirement`, `GitGraph`, `C4`, and `Gap` variants.

## 0.7.0 - 2026-12-05

Observe, decide and project every shared diagram family. Three new public packages
in the contract tier let a consumer walk a diagram as typed events, fold its own
state with the Decider pattern (`State = State + Event`) and render a derived view
with the current theme. Default rendering does not change: with no overrides the
SVG bytes and diagnostics are identical. npm `@moonrockz/diagrams` 0.2.0 exposes
the same functions. See [the guide](docs/guides/reactive-flowcharts.md).

### Added

- `moonrockz/diagrams/observation`: `Tree::of` and one constructor per family index
  a diagram with revision-owned handles. `walk`, `fold` and a resumable `Cursor`
  deliver `Enter`/`Leave` observations with `Continue`, `SkipChildren` and `Stop`
  controls, cumulative limits and iterative traversal.
- `moonrockz/diagrams/decision`: `Decider` with `handle`, `fold`, `replay`,
  `with_context`, `compose` and observation folds, and a bounded execution
  `Session` with explicit activation, correlated completion and stop.
- `moonrockz/diagrams/projection`: logical `View` values with visual keys, semantic
  origins, ordered partial `Override`s (label, shape, status, paints, hidden,
  collapsed, keyed decorations), `Policy` functions, `project`, `apply_overrides`
  and an atomic update `Session`.
- `moonrockz/diagrams-svg`: `resolve`, `RenderContext`, `StatusScheme`,
  `RenderPolicy`, `SvgRenderer::render_view`, `SvgRenderer::render_scene` and
  `ThemedSession` resolve a view against the theme in both variants, check
  contrast and paint status colors and decorations in every family.
- `moonrockz/diagrams-mermaid`: `to_diagram` converts any supported Mermaid source
  to a shared `Diagram`.
- `with_*` update methods on the flowchart, swimlane, state, sequence, BPMN and
  architecture model values.
- npm `@moonrockz/diagrams` 0.2.0: `walk`, `openTraversal`, `nextTraversal`,
  `nextTraversalBatch`, `closeTraversal`, `renderProjection`, `projectView`,
  `overrides`, `renderWith`, `projectWith`, `createDecider`, `createSession` and
  `waitForInput` for every Mermaid family. See
  [the npm guide](docs/npm/projections.md).
- The npm package `@moonrockz/diagrams` (`apps/npm`), with its own version. The
  entry point `@moonrockz/diagrams/mermaid` reads, prints, converts and renders each
  Mermaid family with typed plain-data values. The Release workflow publishes it
  when its version changes on `main`. See [the JavaScript docs](docs/npm/getting-started.md).
- The first npm release of `@moonrockz/diagrams` is 0.1.0, compiled from diagrams.mbt
  0.6.0.
- npm release 0.1.1 of `@moonrockz/diagrams` has the same contents as 0.1.0. It is
  the first release published with npm trusted publishing.
- The npm package `@moonrockz/diagrams-wasm` (`apps/npm/package-wasm`): the same
  library compiled to WebAssembly with garbage collection. The entry point
  `@moonrockz/diagrams-wasm/mermaid` has the functions, types and results of
  `@moonrockz/diagrams/mermaid`, and the package has the same version. It needs
  Node.js 24 or later, or a browser with WebAssembly garbage collection, the JS String
  Builtins and the imported string constants; on another runtime the import fails with
  an error that names the missing feature. It is smaller (0.9 MB packed against 1.2 MB)
  and faster. The Release workflow publishes each package that is not private. See
  [JavaScript with WebAssembly](docs/npm/webassembly.md). In this release the package
  has the shared version 0.2.0 and the reactive functions above, and it stays private,
  so it is not published yet.

### Changed

- The Release workflow publishes the npm package with npm trusted publishing and
  no longer reads the organization secret `NPM_TOKEN`.
- The npm build writes the root entry point `index.js` of `@moonrockz/diagrams` from
  `package.json` and `moon.mod`, so a version change of the npm package touches only
  `package.json`.

## 0.6.0 - 2026-12-05

A smaller public interface. Each module declares the packages that a consumer can
import, in the tiers `contract`, `syntax` and `geometry`. Implementation packages
and helper functions are internal. This release has breaking changes for a consumer
that imports a parser, printer or converter package of Mermaid directly, or that
calls a removed helper function. The tables below give each replacement. The models,
the syntax trees, the functions of the facades and the rendered output do not change.

### Added

- `pkgs/public-api.toml` declares each library package that a consumer can import,
  in the tiers `contract`, `syntax` and `geometry`. `mise run validate:surface` and
  `mise run test:surface-consumer` check it.
- `moonrockz/diagrams/icons`: `registry_keys()` gives the keys of the pinned
  participant registry in lexical order.
- `moonrockz/diagrams-mermaid`: the inventories `swimlane_print_diagnostic_codes`
  and `zenuml_print_diagnostic_codes`.
- `moonrockz/diagrams-mermaid/limits`: the limit types of the Mermaid readers,
  printers and converters.
- `moonrockz/diagrams-mermaid`: one conversion result type for each `to_*` function.

### Changed

- **Breaking:** these implementation packages are internal. A consumer module
  cannot import them. Use the replacement.

  | Old import | Replacement |
  | --- | --- |
  | `moonrockz/diagrams-mermaid/syntax` (`parse`, `diagnostic_codes`) | `read`, `read_diagram` and `diagnostic_codes` of `moonrockz/diagrams-mermaid` |
  | `moonrockz/diagrams-mermaid/syntax` (`arrows`) | No replacement |
  | `moonrockz/diagrams-mermaid/printer` (`print`) | `print` and `print_diagram` of `moonrockz/diagrams-mermaid` |
  | `moonrockz/diagrams-mermaid/flowchart-syntax` (`read`, `diagnostic_codes`) | `read_diagram` and `flowchart_diagnostic_codes` of `moonrockz/diagrams-mermaid` |
  | `moonrockz/diagrams-mermaid/flowchart-syntax` (`check_ast`) | `print_diagram` of `moonrockz/diagrams-mermaid` reports the same findings |
  | `moonrockz/diagrams-mermaid/flowchart-printer`, `state-printer`, `architecture-printer`, `swimlane-printer`, `zenuml-printer` (`print`) | `print_diagram` of `moonrockz/diagrams-mermaid` |
  | `moonrockz/diagrams-mermaid/swimlane-printer` (`diagnostic_codes`) | `swimlane_print_diagnostic_codes` of `moonrockz/diagrams-mermaid` |
  | `moonrockz/diagrams-mermaid/zenuml-printer` (`diagnostic_codes`) | `zenuml_print_diagnostic_codes` of `moonrockz/diagrams-mermaid` |
  | `Limits` of `moonrockz/diagrams-mermaid/swimlane-syntax`, `state-syntax`, `zenuml-syntax`, `architecture-syntax` | `SwimlaneLimits`, `StateLimits`, `ZenumlLimits`, `ArchitectureLimits` of `moonrockz/diagrams-mermaid/limits`, with equal fields, parameters and defaults |
  | `max_metadata_depth` of `moonrockz/diagrams-mermaid/swimlane-syntax` | `max_metadata_depth` of `moonrockz/diagrams-mermaid/limits` |
  | `read` of `moonrockz/diagrams-mermaid/swimlane-syntax`, `state-syntax`, `zenuml-syntax`, `architecture-syntax` | `read_diagram` of `moonrockz/diagrams-mermaid` |
  | `diagnostic_codes` of those four packages | `swimlane_diagnostic_codes`, `state_diagnostic_codes`, `zenuml_diagnostic_codes`, `architecture_diagnostic_codes` of `moonrockz/diagrams-mermaid` |
  | `to_sequence`, `to_swimlane`, `to_flowchart`, `to_state`, `to_architecture` of `moonrockz/diagrams-mermaid/sequence`, `swimlane`, `flowchart`, `state`, `architecture` | The functions of the same names of `moonrockz/diagrams-mermaid` |
  | `convert` of `moonrockz/diagrams-mermaid/zenuml` | `to_zenuml_sequence` of `moonrockz/diagrams-mermaid` |
  | `Conversion` of the six converter packages | `SequenceConversion`, `SwimlaneConversion`, `FlowchartConversion`, `StateConversion`, `ArchitectureConversion`, `ZenumlConversion` of `moonrockz/diagrams-mermaid`, with equal fields |
  | `diagnostic_codes` of the six converter packages | `conversion_diagnostic_codes` and the `*_conversion_diagnostic_codes` values of `moonrockz/diagrams-mermaid` |
  | `trim`, `unquote`, `valid_id`, `decode_content`, `is_space`, `trim_space` and `front_matter_title` of the four parser packages | No replacement |
  | `moonrockz/diagrams-svg/icons` (`registry_keys`) | `registry_keys` of `moonrockz/diagrams/icons` |
  | `moonrockz/diagrams-svg/icons` (symbol catalog), `moonrockz/diagrams-svg/writer` | No replacement. `moonrockz/diagrams-svg` renders the symbols and writes the SVG |
- **Breaking:** helper functions of the tree packages are no longer public. They
  had no purpose for a consumer.

  | Removed | Replacement |
  | --- | --- |
  | `position`, `span` of `moonrockz/diagrams-mermaid/cst` | No replacement. The statements of the typed tree hold their spans |
  | `canonical_json`, `canonical_yaml` of `moonrockz/diagrams-mermaid/swimlane-ast` | No replacement. `print_diagram` writes canonical metadata |
  | `slice`, `span` of `moonrockz/diagrams-plantuml/cst` | No replacement |
  | `trim`, `java_trim`, `has_preprocessor_call`, `kind_of_word` of `moonrockz/diagrams-plantuml/envelope` | No replacement |
  | `member_id`, `value_id`, `read_selectors`, `is_highlight_line` of `moonrockz/diagrams-plantuml/data` | No replacement. The nodes of a `DataTree` hold their identities, and `read` of `json` and `yaml` gives the selectors |
  | `print_value` of `moonrockz/diagrams-plantuml/json`, `java_trim` of `moonrockz/diagrams-plantuml/yaml` | No replacement. `print_body` writes a document |
- **Breaking:** helper functions of the renderer, query and model packages are no
  longer public. They had no purpose for a consumer.

  | Removed | Replacement |
  | --- | --- |
  | `luminance`, `family_of`, `all_families` of `moonrockz/diagrams-svg/theme` | `contrast` for a contrast ratio. `Palette::family` for the colours of a family |
  | `svg_number` of `moonrockz/diagrams-svg/bpmn-layout`, `swimlane-layout`, `railroad-layout`, `data-tree-layout` | No replacement. `moonrockz/diagrams-svg` writes the SVG |
  | `activity`, `family` of `moonrockz/diagrams-svg/bpmn-layout` | No replacement |
  | `family`, `label_text`, `project_label`, `attachment_cost` of `moonrockz/diagrams-svg/swimlane-layout` | No replacement. The labels of a `Geometry` hold the projected text |
  | `diagnostics` of `moonrockz/diagrams-svg/flowchart-layout`, `state-layout` | No replacement. The `Result` of `layout` holds the diagnostics |
  | `channel_color`, `term_colors` of `moonrockz/diagrams-svg/railroad-layout` | No replacement |
  | `display_text`, `kind_of`, `ink_of`, `palette`, `highlight_background`, `label_clearance` of `moonrockz/diagrams-svg/data-tree-layout` | No replacement. The labels of a `Geometry` hold their text and ink |
  | `measure` of `moonrockz/diagrams-svg/architecture-layout` | No replacement |
  | `is_identifier`, `is_capture_name`, `max_projection_fields` of `moonrockz/diagrams-query` | No replacement. `parse` and `compile` report an incorrect name or projection |
  | `tree_namespace` of `moonrockz/diagrams-query/bpmn` | No replacement |
  | `validate_result` of `moonrockz/diagrams/railroad-trace` | `run` calls a provider and validates its result. `validate_trace` validates one trace |

## 0.5.0 - 2026-12-04

Raster export, portable tree queries and a Python package. This release needs
MoonBit 1.0.0-rc1.

### Added

- `moonrockz/diagrams-raster`: portable PNG and JPEG conversion of generated SVG
  and bounded animated GIF export, with explicit fonts, sizes, backgrounds and
  limits. It needs no browser, external program or remote service.
- Raster export, zoom, pan and fit controls in the offline players and the gallery.
  `AnimatedRenderer` accepts `raster_fonts`.
- Accessible Preview and Source tabs in gallery cards and the offline review
  gallery, with original syntax, source downloads and retained viewer state.
- `moonrockz/diagrams-query`: a portable, bounded structural query language
  with Tree-sitter-style patterns, fields, alternations, captures and native
  predicates, text and typed compilation, projections, batches and explicit
  limits. The opt-in `moonrockz/diagrams-query/bpmn` package adapts the BPMN
  document tree; `moonrockz/bpmn` keeps its core-only imports.
- The PyPI package `diagrams.mbt`, which renders Mermaid to SVG in a Python
  process. Version 0.0.2 adds `diagrams_mbt.query` and the BPMN reading,
  inspection, visitor, walk, fold, reduction, event, cursor and graph APIs of
  `diagrams_mbt.bpmn`, through the same MoonBit implementations.

### Changed

- Automatic connectors prefer clear diamond and choice points, use measured
  outline spans and consider route congestion while preserving explicit ports,
  direction hints and supplied BPMN waypoints.
- The Python extension uses a versioned structured boundary (version 2)
  instead of JSON, releases the GIL during native work and while it waits for
  the runtime lock, and serializes all MoonBit runtime access. `render_svg`
  output and diagnostics are unchanged.
- **Breaking:** the libraries need MoonBit 1.0.0-rc1 (`1.0.0-rc1+3c0520448`) or
  later. The source uses the `#derive(...)` attribute, the `exact_view` string API
  and the `empty` and `insert` functions of the immutable hash map.
- `moonrockz/diagrams-raster` uses `walkzzz/image.codec` for GIF. Every version of
  its old dependency `walkzzz/image` is yanked, because its author renamed it. The
  PNG, JPEG and GIF bytes of the qualified raster fixtures are unchanged.
- Mermaid flowchart and swimlane labels `.inf` and `-.inf` stay `Infinity` and
  `-Infinity` on MoonBit 0.10.20 and later, whose core writes non-finite JSON
  numbers as quoted strings.
- All nine public modules use the shared version `0.5.0`.

## 0.4.0 - 2026-10-28

### Added

- Native Mermaid 12.2.0 `stateDiagram` and `stateDiagram-v2`, and PlantUML
  1.2026.9 state blocks and explicit state bodies, with lossless source trees,
  UTF-16 diagnostics, editable typed ASTs and canonical printers.
- Immutable state models with composite and concurrent regions, scoped
  initial/final and history symbols, boundary roles, descriptions, notes and
  bounded structural validation.
- Standalone themed state SVG, public geometry and connector inspection,
  collapsed views, curves, bridges, finite scenarios, node visits and
  structural route/reachability queries in the shared offline player.
- Six distinct gallery sources with themed SVG, exact source downloads and
  offline players, plus model, source compatibility and playback guides.
- Independent pinned state topology corpora, portable acceptance tests and
  fresh model, dedicated-reader and player consumers across four targets.

### Changed

- Exhaustive matches must handle `Diagram::State`, Mermaid parsed/tree state
  cases, PlantUML `Kind::State` and `Document::State`, and state animation,
  graph, visit and SVG node binding cases.
- UML envelope dispatch distinguishes state and activity evidence and reports
  ambiguous input. Explicit body reading selects the intended family.
- All seven public modules use the shared version `0.4.0`.

### Scope

State playback illustrates authored structure and supplied scenarios. It does
not evaluate guards, run actions, restore history or execute state machines.

## 0.3.0 - 2026-10-28

Native PlantUML, Mermaid flowcharts, ZenUML and architecture diagrams, with
clearer connectors and an expanded gallery.

### Added

- `moonrockz/diagrams-plantuml`: native PlantUML 1.2026.9 regex, EBNF, JSON,
  YAML and modern/legacy activity readers, canonical printers and conversion.
  The published library needs no Java, Graphviz or rendering service.
- Regex and EBNF railroad models, ordered JSON/YAML data trees, themed SVG,
  structural exploration, node visits and offline players. Regex matching and
  grammar parsing evidence comes from an explicit external trace provider.
- Mermaid `zenuml` interactions with nested calls, returns, creation,
  try/catch/finally sections and the pinned 523-key participant symbol catalog.
- Mermaid `architecture-beta` groups, services, junctions, explicit ports,
  labelled connections, ordered alignments, SVG and structural playback.
- Native Mermaid 12.2.0 flowchart/graph reading, lossless source trees, typed ASTs,
  canonical printing and independent upstream compatibility fixtures.
- PlantUML 1.2026.9 modern and legacy activity diagrams with typed branches,
  loops, forks, merges, lanes, partitions, notes and directional hints.
- Immutable shared flowchart values, bounded validation, themed standalone SVG,
  public geometry checks, finite motion plans, route/reachability exploration,
  offline players and canonical SVG export.
- Source, theme and player gallery examples, portable corpus rendering gates,
  independent source/canonical reference checks and fresh consumer checks.
- Typed connector options for elbow, rounded-elbow and smooth curved paths,
  default rounded bridge hops at unrelated crossings, optional plain crossings,
  final path inspection and bounded geometry checks.
- Thirty additional distinct gallery sources across all ten diagram families,
  plus six connector comparison views, for 51 published gallery cards.
- A versioned documentation site built with Telescope, with source inspection,
  stable gallery detail routes, downloads and offline player links.

### Changed

- **Breaking:** exhaustive matches on diagram, Mermaid dispatch, PlantUML
  document/kind, sequence frame, animation and SVG scene enums must handle the
  added diagram, activity and exception variants.
- **Breaking visual change:** default crossing bridges and longer marker
  approaches intentionally change affected SVG and HTML output. Omitted line
  style keeps each diagram family's natural form. `Plain` disables bridges.
- Shared offline playback follows the final styled paths and underpass masks,
  including reverse routes, repeated occurrences and configured trace highlights.
  Static downloads equal direct rendering and preserve viewer state.
- Automatic graph routing reserves readable arrow approaches, spreads shared-side
  attachments and uses clear alternate sides for congested routes. Authored
  ports and direction hints retain their sides.
- All seven public modules use the shared version `0.3.0`.

### Scope

- Playback illustrates structure and caller-supplied scenarios. It does not
  execute workflows, evaluate branch conditions or simulate BPMN tokens.
- Complete supplied BPMN geometry stays unchanged by default. Display curves
  and bridges require explicit `style_supplied_bpmn=true`; source waypoints
  remain available and unchanged.
- Frozen source profiles, unsupported assets and preprocessing forms retain
  explicit diagnostics without fetching resources or running source content.

## 0.2.0 - 2026-10-25

BPMN documents, diagrams and playback, plus native Mermaid swimlanes.

### Added

- `moonrockz/bpmn`: an independent portable BPMN XML reader and writer, with
  lossless source reproduction, structural validation, reference resolution,
  containment traversal and graph queries. It retains diagram interchange and
  vendor extensions and imports only MoonBit core.
- `moonrockz/diagrams-bpmn`: process and collaboration views, supplied diagram
  interchange geometry, and bounded automatic layout and routing.
- Pure motion plans and bounded structural exploration for sequence, BPMN and
  swimlane diagrams, including explicit concurrent scenarios and route choices.
- `moonrockz/diagrams-animated`: standalone offline HTML playback with seeking,
  speed controls, keyboard navigation, reduced motion and canonical SVG export.
- Native Mermaid 12.2.0 `swimlane-beta` reading, a lossless CST, typed AST,
  canonical printing and immutable swimlane models. SVG rendering supports all
  flow directions, nested and collapsed responsibility groups, unowned nodes,
  vector shapes and distinct parallel connections. Playback supports reverse
  routes and individual connection selection.
- BPMN and swimlane module guides, source examples, dark/light SVG review
  galleries and offline players. The docs site renders native swimlane fences.
- Shared OpenSpec workflows for Codex, Claude, Grok, Cursor, Muse and Copilot.

### Changed

- **Breaking:** exhaustive matches on public diagram, animation, motion and SVG
  scene enums must handle the new BPMN, swimlane and orientation variants.
  Existing sequence-specific Mermaid entry points remain available.
- All six public modules use the shared version `0.2.0`.

### Fixed

- Multi-kind Mermaid dispatch preserves headers after inline directives and on
  the closing line of multiline directives.
- Self-loops of hidden descendants stay hidden when their group or lane is
  collapsed. Visible self-loops and boundary handoffs remain available.

### Scope

- BPMN choreography and conversation data are retained; their rendering is
  deferred. Playback illustrates drawn structure and explicit scenarios; it
  does not execute BPMN processes or simulate tokens.
- Swimlane image/icon assets and unknown shapes produce explicit rendering
  errors. Rendering does not fetch author resources or execute author content.

## 0.1.0 - 2026-10-24

Initial workspace for diagrams.mbt. It shares the setup of the other moonrockz
projects, such as moonrockz/moon-lander.

### Added

- The `moonrockz/diagrams` library package.
- An immutable sequence model, link and render-property contracts, structured
  diagnostics and a common renderer trait.
- `moonrockz/diagrams-mermaid`: a lossless Mermaid 12.2.0 sequence reader,
  typed AST, canonical printer, semantic diagnostics and model conversion.
- `moonrockz/diagrams-svg`: complete sequence layout, legibility checks and
  standalone archify-style SVG with adaptive and fixed dark and light themes.
- A frozen corpus of 38 Mermaid examples, cross-target SVG snapshots, browser
  checks and a dark/light review gallery.
- Beads and OpenSpec integration for work tracking and specifications.
- A docs site on GitHub Pages, built with the shared moonrockz site tool.
- CI, release and site workflows.

### Fixed

- The workspace repository URL points to `moonrockz/diagrams.mbt`.
