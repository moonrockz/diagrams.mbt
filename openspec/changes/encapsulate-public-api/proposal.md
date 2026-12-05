# Proposal

## Why

A consumer can import all 72 library packages, because no module uses internal packages. 49 of these packages have no importer outside their own module except tests. Thus parsers, printers, converters and renderer helpers are part of the published interface, and each of them is a compatibility obligation. A planned TypeScript and npm binding must map the public interface, so the interface must first contain only what a consumer needs.

## What Changes

- Declare the public packages of each published module in one tracked manifest. Each public package has one tier: `contract`, `syntax` or `geometry`.
- **BREAKING** Move 20 implementation packages under `internal/` directories. A consumer cannot import them after this change:
  - `diagrams-mermaid`: the six printers, the six parsers and the six converters. The facade `moonrockz/diagrams-mermaid` supplies the same read, print and conversion operations.
  - `diagrams-svg`: `icons` and `writer`.
- **BREAKING** Move the four Mermaid limit types from the parser packages to a new public package `moonrockz/diagrams-mermaid/limits`. The Mermaid facade returns conversion result types that it owns, with the same fields as before.
- Keep the Mermaid CST and AST packages and the PlantUML document packages public, as the `syntax` tier. A caller can continue to read source, change a typed tree and print it.
- Keep the eight `diagrams-svg` layout packages public, as the `geometry` tier. Accepted specifications require public geometry and legibility checks, and this change does not remove them.
- **BREAKING** Remove helper functions from public packages when only the package itself or sibling packages use them. Helpers that sibling packages share move to an internal package.
- **BREAKING** Make the facade the only way to read, print and convert Mermaid. A consumer that only reads Mermaid then also compiles the renderer packages that the facade imports for `render_svg`. The qualifications `test:state-consumer` and `test:flowchart-consumer` change their Mermaid reader consumers to the facade.
- Retire the API pages and anchors of the moved packages and removed declarations on the docs site. The compatibility baseline gets a retirement list, and the check continues to fail for each removal that the list does not name.
- Add a validation task. It fails when a library package is importable but not declared, when a declared package is absent, or when the interface of a declared package names an internal package.
- Add a fresh-consumer check on all four targets. It uses declared packages only, and it shows that the import of an internal package fails.
- Update the guides, READMEs, acceptance suites and task scripts that name the moved packages.

## Capabilities

### New Capabilities

- `public-api-surface`: The declared public packages and tiers of the published modules, the rule that all other packages are internal, the operations that must stay available through declared packages, and the validation that keeps the declaration true.

### Modified Capabilities

- `project-site`: The documentation compatibility requirement permits the retirement of an API route or anchor when its package becomes internal or its declaration leaves the public interface. A reviewed retirement list must name each one.

The accepted reading, printing, conversion, rendering, geometry and query requirements stay as they are. Only the packages through which a consumer gets these operations change.

## Scope and Non-goals

In scope: the modules `diagrams-mermaid`, `diagrams-plantuml`, `diagrams-svg`, `diagrams-query`, `diagrams-raster`, `diagrams-animated`, `diagrams-bpmn` and the model packages of `diagrams`.

Out of scope:

- The npm package, TypeScript declarations and JS or WASM binding layer. A later change defines them. That change will map the `contract` and `syntax` tiers, so that a tool author can read, print and convert source and work with the syntax trees. It can leave the `geometry` tier out.
- The generated BPMN typed accessors in `moonrockz/bpmn`. They are a complete, schema-derived typed view and stay public.
- A split of the PlantUML format packages into separate tree and parser packages. Each PlantUML package stays whole in the `syntax` tier.
- A change to the visibility of types (`pub`, `pub(all)`) or to derived traits. The audit found that type visibility is correct.
- A change to parse results, diagnostics, printed text, geometry or SVG bytes.
- A redesign of facade signatures, for example one combined limits value for all Mermaid diagram kinds.
- A version change, a release or a publication. These need separate owner approval.

## Tracking

Epic `diagrams-832` tracks the change, with one story for each numbered task group (`diagrams-832.1` to `diagrams-832.5`). `tasks.md` records the IDs and the dependencies. Archive the change in the pull request of the last task group. Close and sync the stories only after the merge, with the pull request and the merge SHA.

## Impact

- Packages that move: `pkgs/diagrams-mermaid/{printer,syntax,flowchart-syntax,architecture-printer,flowchart-printer,state-printer,swimlane-printer,zenuml-printer,architecture-syntax,state-syntax,swimlane-syntax,zenuml-syntax,architecture,flowchart,sequence,state,swimlane,zenuml}` and `pkgs/diagrams-svg/{icons,writer}`. Their checked-in `pkg.generated.mbti` files move with them.
- New package: `pkgs/diagrams-mermaid/limits`. Changed interface: `pkgs/diagrams-mermaid/pkg.generated.mbti`.
- Smaller interfaces after the helper removal in `diagrams-mermaid`, `diagrams-plantuml`, `diagrams-svg`, `diagrams-query` and `diagrams`.
- Acceptance suites in `tests/` that import the moved packages: `architecture-acceptance`, `flowchart-mermaid-acceptance`, `state-mermaid-acceptance`, `swimlane-acceptance`, `zenuml-acceptance` and `zenuml-integration`.
- Consumer qualifications that import the moved packages: `scripts/test-state-consumer.mbtx` and `scripts/test-flowchart-consumer.mbtx`.
- Task scripts with paths into moved packages: `scripts/swimlane-corpus.mbtx`, `scripts/native-mermaid-corpus.mbtx`, `scripts/native-mermaid-reference.mbtx`, `scripts/icon-catalog.mbtx` and `scripts/python-wheels.mbtx`.
- Docs site: `scripts/site-compatibility.mbtx`, `apps/site/fixtures/compatibility/routes.json` and `apps/site/README.md`.
- Documentation: `docs/guides/mermaid-states.md`, the module READMEs and `CHANGELOG.md`.
- Consumers on mooncakes.io who import a moved package or a removed helper must change their imports at the next release. The apps in this repository (`apps/site`, `apps/python-native`, `apps/raster-browser`) import facades only and need no source change.
- No dependency change.
