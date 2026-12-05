# Proposal

## Why

JavaScript and TypeScript tools cannot use diagrams.mbt today. The library builds
for the `js` target, but its compiled values have no stable form for a caller:
an enum value arrives as an object with positional fields and the generated
types are `any`. Release 0.6.0 declared the public packages in tiers, so a
binding can now map a known surface. The owner wants an npm package under the
scope `@moonrockz` that gives tool authors the parsers, the printers, the
converters and the syntax trees, and not only rendering.

## What Changes

- Add the npm package `@moonrockz/diagrams`. It is an ES module package with
  bundled TypeScript types and no runtime dependency. It has its own version,
  which starts at 0.1.0 and is independent of the library version.
- Add the entry point `@moonrockz/diagrams/mermaid`. It reads, prints, converts
  and renders Mermaid through the same MoonBit code as the library. It gives the
  concrete and typed syntax trees of each Mermaid diagram family, the diagram
  models that the converters return, the limits and the diagnostics.
- Give each value as plain data. An object type has the fields of the MoonBit
  type. A value with alternatives has a `kind` discriminant, and the TypeScript
  types are discriminated unions. A caller can change a typed syntax tree and
  give it back to a printer or a converter.
- Add an unpublished workspace module `apps/npm` with the MoonBit side of the
  binding, and a generator that writes the value codecs and the TypeScript types
  from the checked-in package interfaces. A check fails when the generated files
  are not current.
- Add verification: codec tests on the four targets, parity tests against the
  direct MoonBit results, a type check of a TypeScript consumer, and a fresh
  consumer that installs the packed tarball.
- Add a publication path in the Release workflow. It publishes only after an
  owner-approved change of the package version merges to `main`. The first
  publication uses the organization secret `NPM_TOKEN`. The owner changes to
  npm trusted publishing after that.
- Add documentation: the package README, a guide and the publishing rules.

## Capabilities

### New Capabilities

- `npm-package`: The npm package `@moonrockz/diagrams`: its identity and format,
  the Mermaid entry point, the plain-data value contract, parity with the
  library, verification before publication and the publication path.

### Modified Capabilities

None.

## Out of Scope

- Entry points for PlantUML, BPMN, the query language, raster export and
  playback. Each is a later change that uses the same binding rules.
- The packages of the `geometry` tier.
- Visitor APIs for the Mermaid and PlantUML trees. The first release gives plain
  data. Visitors need a library change first.
- Rendering of a diagram model that JavaScript code constructed. In the first
  release, a model is a result of a converter. A caller renders from source
  text, or changes a typed syntax tree and prints it.
- A CommonJS build, a UMD build and a CDN bundle.
- A WebAssembly build of the package.
- Changes to the published MoonBit modules or to the Python package.
- The release of version 0.1.0. That is a separate pull request that the owner
  approves.

## Tracking

The owner asked for npm publication on 2026-12-05 and chose these points on the
same day: one change with a proof as its first task group, Mermaid as the first
surface, an independent package version that starts at 0.1.0, and plain data
values without visitors. The owner approved the change on 2026-12-05. Epic
`diagrams-5f2` tracks the change, with one story for each numbered task group
(`diagrams-5f2.1` to `diagrams-5f2.4`). `tasks.md` records the IDs and the
dependencies. Archive the change in the pull request of the last task group.
Close and sync the stories only after the merge, with the pull request and the
merge SHA.

## Impact

- New unpublished workspace member `apps/npm` and its registration in
  `moon.work`. It imports declared packages of the `contract` and `syntax` tiers
  only.
- New task scripts and mise tasks for generation, build, test and the fresh
  consumer. New pinned tools for the TypeScript check and the bundle step.
- New jobs in `.github/workflows/release.yml` and in the CI workflow.
- Changes to `AGENTS.md`, `CONTRIBUTING.md`, `README.md` and `CHANGELOG.md` for
  the new package and its publishing rules.
- No change to the public MoonBit APIs, to rendered output or to the Python
  package.
