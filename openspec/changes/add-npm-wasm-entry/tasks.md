# Tasks

## 1. Prove and measure the WebAssembly build on the state family

Bead: diagrams-no5.1

This group is the tracer bullet and the decision point of design MEAS-1. It ends with
an owner decision. Groups 2 to 4 start only if the owner accepts the measurements.

- [x] 1.1 Add `wasm-gc` to `apps/npm/mermaid` with a link entry that exports the state functions (`readDiagram`, `printDiagram`, `toState`, `renderSvg`) and `use-js-builtin-string` (designs WASM-1 and STR-1); verify `moon build --target wasm-gc --release apps/npm/mermaid` writes a module whose exports have these names, or record why one package cannot have both link entries and use the fallback package of WASM-1.
- [x] 1.2 Write a first `mermaid-wasm.core.js` with the base64 bytes, the `wasm:js-string` fallback functions, the garbage collection check and top-level `await` (designs LOAD-1, STR-1 and RT-1), and a first `mermaid-wasm.js`; verify a Node.js test imports it and reads, prints, converts and renders a state diagram with synchronous calls.
- [x] 1.3 Run the state parity fixtures through the WebAssembly entry point against the oracle files; verify each result is equal to its oracle file, and report each difference as a bead.
- [x] 1.4 Record the measurements of design MEAS-1 in `apps/npm/MEASUREMENTS.md`, also for the separate-file alternative of design LOAD-1 and for the fallback string functions; verify each number has its command, host and versions.
- [x] 1.5 Give the owner the measurements and the suggested rule of design MEAS-1, and record the decision in design MEAS-1; if the owner stops the change, remove the experimental build and keep only the measurements, and verify `mise run check` passes.

## 2. Complete the WebAssembly entry point

Bead: diagrams-no5.2

Depends on group 1 and the owner decision.

- [x] 2.1 Make `scripts/npm-binding.mbtx` write the `wasm-gc` export list, `mermaid-wasm.js` and the one-line `mermaid-wasm.d.ts` of design API-1 for all 26 functions, and make its check compare them; verify the script tests cover the new files and `mise run validate:npm-binding` fails when one is not current.
- [x] 2.2 Make `scripts/npm-package.mbtx build` compile the `wasm-gc` module and write `mermaid-wasm.core.js`; verify `mise run npm:build` writes it from a clean tree, and add the new built files to `apps/npm/.gitignore`.
- [x] 2.3 Run all parity fixtures, the limits scenarios and the validation scenarios of `apps/npm/tests` against both entry points (design TEST-2); verify each WebAssembly result is equal to its oracle file and each validation error has the same path and message as the JavaScript entry point.
- [x] 2.4 Add a Node.js test for the error of design RT-1, with WebAssembly garbage collection not available; verify the error names the missing feature and `@moonrockz/diagrams/mermaid`.
- [x] 2.5 Update `apps/npm/README.md` with the new files and tasks; verify each named file and task exists.

## 3. Build and verify the package `@moonrockz/diagrams-wasm`

Bead: diagrams-no5.3

Depends on group 2. The owner changed the packaging to two packages after group 2
(designs PKG-W, API-1, VER-1 and BLD-2).

- [x] 3.1 Add `apps/npm/package-wasm` with the `package.json` of design PKG-W (`"private": true`, the version of the JavaScript package), a first `README.md` and `NOTICE`; verify `npm pack --dry-run` in that directory lists only the allow-list.
- [x] 3.2 Make `scripts/npm-package.mbtx build` write the WebAssembly core as `apps/npm/package-wasm/mermaid.core.js`, copy the wrapper, the types, the runtime and the license files into the directory, and write its `index.js`; remove `mermaid-wasm.js`, `mermaid-wasm.d.ts` and their generator code and check (design API-1), and update both `.gitignore` entries; verify `mise run npm:build` from a clean tree writes each file of the allow-list, and `mise run validate:npm-binding` passes.
- [x] 3.3 Make the build and the validation fail when the two package versions differ (design VER-1); verify a script test covers equal and different versions.
- [x] 3.4 Point the Node.js tests, the runtime-error test and the measurement scripts at `apps/npm/package-wasm` (design TEST-2), with the error text of design RT-1 that names `@moonrockz/diagrams`; verify `mise run test:npm` passes for both packages.
- [x] 3.5 Make `scripts/test-npm-consumer.mbtx` pack each package, check each allow-list and the budgets of design BLD-2, and install each tarball alone in its own empty project; run the scenarios of the WebAssembly package with many calls of each operation on Node.js 24 and on the pinned Node.js, check the errors on Node.js 20 and Node.js 22 with the JavaScript package still working there, and render through both packages in Chromium; verify `mise run test:npm-consumer` passes, and fails when the WebAssembly module is missing.
- [x] 3.6 Add an example of the WebAssembly package to the strict TypeScript consumer; verify `mise run test:npm` type-checks and runs it.

## 4. Release both packages

Bead: diagrams-no5.5

Depends on group 3.

- [x] 4.1 Make `release:npm-plan` give the packages to publish (design REL-2): each manifest that is not private, not 0.0.0 and whose version the registry does not have; verify script tests cover none, one and both packages, and a private package.
- [x] 4.2 Make `npm-package.yml` build, verify and upload both tarballs, and the job `npm` of `release.yml` publish each tarball of the plan with provenance, the JavaScript package first, without a change of the workflow name, the environment `npm` or the name `@moonrockz/diagrams`; give only the step of `@moonrockz/diagrams-wasm` the secret `NPM_TOKEN` for its first publication (design REL-3); verify `mise run lint` (yamllint) and `actionlint` pass and the comments of `release.yml` describe both packages and the temporary token.
- [x] 4.3 Update the publishing rules of `AGENTS.md` and the landing and release steps of `CONTRIBUTING.md` for the second package and the steps of design REL-3 (token for the first publication, then the trusted publisher and the removal of the token); verify each named file, task, workflow and environment exists.
- [ ] 4.4 Verify the CI job `npm package` and the Release dry run pass on the pull request with both packages.

## 5. Document the packages and archive the change

Bead: diagrams-no5.4

Depends on group 4.

- [x] 5.1 Document `@moonrockz/diagrams-wasm` in `apps/npm/package-wasm/README.md`, in `apps/npm/package/README.md` and in `docs/npm`: when to use it, the install and the import, the lowest Node.js and browser versions of design RT-1, the error on an older runtime, and that a caller uses one of the two packages (design API-1); verify the example blocks agree with the example files (`mise run test:npm`).
- [x] 5.2 Add the package to `CHANGELOG.md` under Unreleased; verify the text names the package, the import path and the runtime requirement.
- [ ] 5.3 Archive the change with `mise exec -- openspec archive add-npm-wasm-entry`, and update the Purpose of the main spec, which names one package; verify `mise exec -- openspec validate --all --strict` passes and the main spec `openspec/specs/npm-package/spec.md` has the new requirements.

## Workflow follow-up

- Follow AGENTS.md and CONTRIBUTING.md for review, landing and tracker closure: close
  each story after its pull request merges, with the pull request and the merge SHA,
  and close the epic after the last story.
- The npm release of both packages (expected 0.2.0) is a separate pull request that the
  owner approves. Its merge publishes both packages through the Release workflow, the
  WebAssembly package with the token of design REL-3. After it, the owner adds the
  trusted publisher of `@moonrockz/diagrams-wasm`, and a follow-up pull request removes
  the token from `release.yml`.
