# Tasks

## 1. Prove the binding on the state family

Bead: to be made after the owner approves the change.

This group is the tracer bullet. It takes one diagram family through each layer
and records the measurements that designs PKG-2, DATA-3 and BLD-1 need.

- [ ] 1.1 Add the unpublished module `apps/npm` to `moon.work` with the packages `codec` and `mermaid` of design MOD-1; verify `mise run validate:surface` and `mise run lint` pass and the entry package builds for the `js` target.
- [ ] 1.2 Add `scripts/npm-binding.mbtx` with the interface reader, the rules of design DATA-1 and DATA-2 and a check mode, and `apps/npm/binding.toml` for the state family (`read_diagram`, `print_diagram`, `to_state`, `render_svg`); verify its script tests cover each mapping rule and each failure of design GEN-1, and that `mise run test:scripts` runs them.
- [ ] 1.3 Generate the codec for the state family and add the codec tests: round trip of each state corpus source, reviewed golden files for each mapping rule, and refusal of each kind of incorrect value with its path; verify the tests pass on the four targets.
- [ ] 1.4 Generate the wrapper and the types, add `apps/npm/package` with a private `package.json` at version 0.0.0, and add `scripts/npm-package.mbtx` with the mise tasks `npm:generate`, `npm:build` and `test:npm`; verify a Node.js test reads, changes, prints, converts and renders a state diagram through the package.
- [ ] 1.5 Add the native oracle and the parity test for the state fixtures, including malformed source and a source with a non-BMP character; verify each package result is equal to its oracle file.
- [ ] 1.6 Measure and record in `apps/npm/MEASUREMENTS.md`: the size of the entry module and of the tarball, the time of the JSON step against the read operation for the largest state source, and the size of a second entry point that has only `render_svg`; verify each number has its command, and change design PKG-2, DATA-3 or BLD-1 if a result is against its assumption.

## 2. Map the complete Mermaid surface

Bead: to be made after the owner approves the change.

Depends on group 1.

- [ ] 2.1 Extend the manifest to all functions of design SURF-1 and all Mermaid families; verify the generator check passes, each public type of a mapped package has a mapping or a listed exclusion with a reason, and the generated `mermaid.d.ts` has no `any`.
- [ ] 2.2 Extend the codec tests and the parity fixtures to the sequence, flowchart, swimlane, ZenUML and architecture corpora; verify decode of encode is equal for each corpus source on the four targets and each package result is equal to its oracle file.
- [ ] 2.3 Add the limits scenarios and the validation scenarios of the specification for each family: a partial limits object, a limit that stops a read, an unknown `kind`, a missing required property and a number that is not an integer; verify the Node.js tests pass and a call after a validation error gives the correct result.
- [ ] 2.4 Add the hand-written `renderSvg` options of design SURF-3 and the diagnostic code lists; verify the SVG text for each render fixture is byte-for-byte equal to the oracle and each code list is equal to the MoonBit list.

## 3. Package, type-check and verify a fresh consumer

Bead: to be made after the owner approves the change.

Depends on group 2.

- [ ] 3.1 Complete the package format of design PKG-3 with the root entry point, `README.md`, `LICENSE` and `NOTICE`; verify `npm pack --dry-run` lists only the files of the allow-list and the package has no dependency and no script.
- [ ] 3.2 Add the strict TypeScript consumer with a pinned `typescript`: narrowing from `kind`, a tree change, each example of the README, and one incorrect call that must not compile; verify `mise run test:npm` runs the compiler and fails when the incorrect call compiles.
- [ ] 3.3 Add `scripts/test-npm-consumer.mbtx` and the mise task `test:npm-consumer` of design TEST-1: install the tarball in an empty project without the network, run the scenarios on Node.js 20 and on the pinned version, load the entry point in the pinned Chromium, and check the budget; verify the task fails for a tarball above the budget and for a file outside the allow-list.
- [ ] 3.4 Add the reusable workflow `.github/workflows/npm-package.yml`, call it from the CI workflow and make `ci-ok` need it; verify the job passes on the pull request and uploads the tarball as an artifact.
- [ ] 3.5 Add `docs/npm/` with the getting-started guide and the value contract page, and the tasks and one paragraph in the root `README.md`; verify each example is a file of the TypeScript consumer and `mise run validate:examples` and the site build pass.

## 4. Add the publication path

Bead: to be made after the owner approves the change.

Depends on group 3.

- [ ] 4.1 Add `release:npm-plan` to `scripts/release.mbtx` with tests: no release for a private package, for version 0.0.0 and for a version that the registry has; verify `mise run test:scripts` passes.
- [ ] 4.2 Add the plan step and the job `npm` with the environment `npm` to `.github/workflows/release.yml` as design REL-1 gives; verify a dry run of the workflow on the pull request builds and verifies the tarball and publishes nothing.
- [ ] 4.3 Add the publishing rules of the package to `AGENTS.md` and `CONTRIBUTING.md`, and the package to `CHANGELOG.md`; verify the text names the version source, the owner approval, the token and the planned change to trusted publishing.
- [ ] 4.4 Verify the result against the specification: `mise run check`, `mise run test:npm`, `mise run test:npm-consumer` and `mise exec -- openspec validate --all --strict` pass, and each scenario of `specs/npm-package/spec.md` has a test.

## Workflow follow-up

- Archive the change in the pull request of group 4 with `mise exec -- openspec archive publish-npm-package --yes`.
- After each merge, close the bead of the group with the pull request and the merge SHA, close the epic when all groups are closed, and sync.
- The release of version 0.1.0 is a separate pull request that sets the version and removes `"private"`. It needs the approval of the owner; its merge publishes the package.
- After the first publication, the owner configures npm trusted publishing for `release.yml` and the environment `npm`. A follow-up pull request then removes `NPM_TOKEN` from the job.
