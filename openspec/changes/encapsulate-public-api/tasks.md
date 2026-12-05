# Tasks

Epic: diagrams-832

## 1. Declare the surface and move the packages that no interface names

Bead: diagrams-832.1

- [x] 1.1 Add `pkgs/public-api.toml` with the `contract`, `syntax` and `geometry` tiers from design TIER-1 and a `transitional` table for the ten Mermaid parsers and converters that group 2 moves; verify each of the 72 current library packages is in exactly one table.
- [x] 1.2 Add `scripts/validate-surface.mbtx` and the mise task `validate:surface` with the three checks of design CHK-1, and make `validate` depend on it; verify with script tests in `mise run test:scripts` that an undeclared package, a stale entry and an interface that names an internal package each fail with the package name, and that the repository passes.
- [x] 1.3 Move `printer`, `syntax`, `flowchart-syntax` and the five `*-printer` packages of `diagrams-mermaid` and `icons` and `writer` of `diagrams-svg` under `internal/`, with their `pkg.generated.mbti` files, and update the `moon.pkg` imports; verify `mise run lint` and `mise run test` pass and the interfaces of the moved packages have no content change.
- [x] 1.4 Change the calls of `architecture-acceptance`, `flowchart-mermaid-acceptance`, `state-mermaid-acceptance` and `swimlane-acceptance` to the moved parsers and printers to `@mermaid.read_diagram` and `@mermaid.print_diagram`, and move the icon catalog and writer assertions of `zenuml-integration` to tests in `pkgs/diagrams-svg`; verify these suites pass on all four targets with no change to stored snapshots.
- [x] 1.5 Change the Mermaid reader consumers of `scripts/test-state-consumer.mbtx` and `scripts/test-flowchart-consumer.mbtx` to read, print and convert through `moonrockz/diagrams-mermaid` as in design MMD-3; verify `mise run test:state-consumer` and `mise run test:flowchart-consumer` pass on all four targets.
- [x] 1.6 Update the paths in `scripts/icon-catalog.mbtx` and `scripts/python-wheels.mbtx`; verify `mise run validate:icons` passes and `mise run python-native:wheels` packs the icon notices from the new path.
- [x] 1.7 Add the `retired_pages` and `retired_anchors` keys of design SITE-1 to `scripts/site-compatibility.mbtx`, list the routes of the ten moved packages that the baseline holds in `apps/site/fixtures/compatibility/routes.json`, and replace the no-recapture note in `apps/site/README.md` with the retirement rule; verify with script tests that a listed removal passes and an unlisted removal fails, and that `mise run check:site-compatibility -- --out _site/next` passes on a fresh `next` build.
- [x] 1.8 Add `scripts/test-surface-consumer.mbtx` and the mise task `test:surface-consumer` as in design TEST-2; verify a fresh consumer builds with every declared package on wasm, wasm-gc, js and native, and that an import of `moonrockz/diagrams-svg/internal/writer` fails with the visibility error.
- [x] 1.9 Add the task rows to `README.md`, add a section on declared packages and tiers to `CONTRIBUTING.md`, and add the first rows of the import migration table to `CHANGELOG.md`; verify `mise run check` passes.

## 2. Hide the Mermaid parsers and converters behind the facade

Bead: diagrams-832.2

Depends on group 1.

- [ ] 2.1 Add the declared package `moonrockz/diagrams-mermaid/limits` with `SwimlaneLimits`, `StateLimits`, `ZenumlLimits` and `ArchitectureLimits` as in design MMD-1, and use them in the parsers, printers, converters and the facade; verify the fields, constructor parameters and default values equal those of the replaced types with a test that compares each default.
- [ ] 2.2 Add the six facade conversion result types of design MMD-2 and return them from the `@mermaid.to_*` functions; verify the facade interface names no converter package and the README doc tests of `diagrams-mermaid` pass.
- [ ] 2.3 Move `architecture-syntax`, `state-syntax`, `swimlane-syntax`, `zenuml-syntax`, `architecture`, `flowchart`, `sequence`, `state`, `swimlane` and `zenuml` of `diagrams-mermaid` under `internal/`, and move them out of the `transitional` table; verify `mise run validate:surface` passes and the facade interface imports only declared packages.
- [ ] 2.4 Change the remaining calls of the six affected acceptance suites to `@mermaid.read_diagram`, `@mermaid.to_*` and the `@limits` constructors; verify the suites pass on all four targets and each stored corpus result, diagnostic and SVG snapshot is unchanged.
- [ ] 2.5 Update the paths in `scripts/swimlane-corpus.mbtx`, `scripts/native-mermaid-corpus.mbtx` and `scripts/native-mermaid-reference.mbtx`; verify `mise run validate:swimlane-corpus` and `mise run validate:native-mermaid-corpus` pass with no change to a generated file.
- [ ] 2.6 Extend `test:surface-consumer` with the two Mermaid scenarios of the specification: convert a state tree with caller limits and read the result, and change a state label and print the tree; verify both pass on all four targets with declared packages only.
- [ ] 2.7 Add the routes of the ten packages that this group moves, and the anchors that leave the facade page, to the retirement list; verify `mise run check:site-compatibility -- --out _site/next` passes on a fresh `next` build.
- [ ] 2.8 Change `docs/guides/mermaid-states.md` and the `diagrams-mermaid` README to the facade calls, list the declared packages and tiers in the README, and complete the Mermaid rows of the migration table in `CHANGELOG.md`; verify `mise run validate:examples`, `mise run test:state-consumer`, `mise run test:flowchart-consumer` and `mise run test:python-native` pass.

## 3. Remove the helpers of the syntax packages

Bead: diagrams-832.3

Depends on group 2.

- [ ] 3.1 Apply the rule of design HELP-1 to each candidate of the Mermaid `syntax` tier packages: make package-only helpers private and move sibling-only helpers to an internal support package; verify the `pkg.generated.mbti` diff shows only the reviewed removals and `mise run test -- native` passes.
- [ ] 3.2 Apply the rule to each candidate of the nine PlantUML packages and the PlantUML facade; verify the `pkg.generated.mbti` diff shows only the reviewed removals, and `mise run test:plantuml-consumer` and `mise run validate:plantuml-corpus` pass.
- [ ] 3.3 Add the anchors of the removed helpers to the retirement list; verify `mise run check:site-compatibility -- --out _site/next` passes on a fresh `next` build.
- [ ] 3.4 List the declared packages and tiers in the `diagrams-plantuml` README, change `docs/guides/plantuml-states.md` if it names a removed helper, and add the removed helpers to `CHANGELOG.md`; verify `mise run validate:examples` passes.

## 4. Remove the helpers of the renderer, query and model packages

Bead: diagrams-832.4

Depends on group 2.

- [ ] 4.1 Apply the rule of design HELP-1 to each candidate of `diagrams-svg/theme` and the eight layout packages; verify the `pkg.generated.mbti` diff shows only the reviewed removals, the `layout` and `check` examples of the `diagrams-svg` README pass as doc tests, and `mise run gallery` reports unchanged snapshots.
- [ ] 4.2 Apply the rule to each candidate of `diagrams-query`, `diagrams-query/bpmn` and the model packages of `diagrams`; verify the `pkg.generated.mbti` diff shows only the reviewed removals, and `mise run test:query-consumer`, `mise run test:state-consumer`, `mise run test:flowchart-consumer` and `mise run test:python-native` pass.
- [ ] 4.3 Add the anchors of the removed helpers to the retirement list; verify `mise run check:site-compatibility -- --out _site/next` passes on a fresh `next` build.
- [ ] 4.4 Extend `test:surface-consumer` with the geometry scenario of the specification: compute the geometry of a state model and check it against a palette; verify it passes on all four targets with declared packages only.
- [ ] 4.5 List the declared packages and tiers in the READMEs of `diagrams-svg`, `diagrams-query` and `diagrams`, and add the removed helpers to `CHANGELOG.md`; verify `mise run validate:examples` passes.

## 5. Close the transition and check the full workspace

Bead: diagrams-832.5

Depends on groups 3 and 4.

- [ ] 5.1 Remove the `transitional` table from `pkgs/public-api.toml` and from `scripts/validate-surface.mbtx`; verify a manifest with a `transitional` table fails validation.
- [ ] 5.2 Verify the result against the specification: `mise run check`, `mise run test:surface-consumer`, `mise run test:bpmn-consumer`, `mise run test:raster-consumer`, `mise run test:site-consumer` and `mise exec -- openspec validate --all --strict` pass, and the manifest declares 53 packages with 20 packages under `internal/` plus the support packages of groups 3 and 4.

## Workflow follow-up

- Archive the change in the pull request of group 5 with `mise exec -- openspec archive encapsulate-public-api --yes`.
- After each merge, close the bead of the group with the pull request and the merge SHA, close the epic when all groups are closed, and sync.
- The version change and the release that carry this breaking change need separate owner approval.
