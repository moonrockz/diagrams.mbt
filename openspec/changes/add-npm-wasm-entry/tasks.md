# Tasks

## 1. Prove and measure the WebAssembly build on the state family

Bead: to be created after owner approval

This group is the tracer bullet and the decision point of design MEAS-1. It ends with
an owner decision. Groups 2 to 4 start only if the owner accepts the measurements.

- [ ] 1.1 Add `wasm-gc` to `apps/npm/mermaid` with a link entry that exports the state functions (`readDiagram`, `printDiagram`, `toState`, `renderSvg`) and `use-js-builtin-string` (designs WASM-1 and STR-1); verify `moon build --target wasm-gc --release apps/npm/mermaid` writes a module whose exports have these names, or record why one package cannot have both link entries and use the fallback package of WASM-1.
- [ ] 1.2 Write a first `mermaid-wasm.core.js` with the base64 bytes, the `wasm:js-string` fallback functions, the garbage collection check and top-level `await` (designs LOAD-1, STR-1 and RT-1), and a first `mermaid-wasm.js`; verify a Node.js test imports it and reads, prints, converts and renders a state diagram with synchronous calls.
- [ ] 1.3 Run the state parity fixtures through the WebAssembly entry point against the oracle files; verify each result is equal to its oracle file, and report each difference as a bead.
- [ ] 1.4 Record the measurements of design MEAS-1 in `apps/npm/MEASUREMENTS.md`, also for the separate-file alternative of design LOAD-1 and for the fallback string functions; verify each number has its command, host and versions.
- [ ] 1.5 Give the owner the measurements and the suggested rule of design MEAS-1, and record the decision in design MEAS-1; if the owner stops the change, remove the experimental build and keep only the measurements, and verify `mise run check` passes.

## 2. Complete the WebAssembly entry point

Bead: to be created after owner approval

Depends on group 1 and the owner decision.

- [ ] 2.1 Make `scripts/npm-binding.mbtx` write the `wasm-gc` export list, `mermaid-wasm.js` and the one-line `mermaid-wasm.d.ts` of design API-1 for all 26 functions, and make its check compare them; verify the script tests cover the new files and `mise run validate:npm-binding` fails when one is not current.
- [ ] 2.2 Make `scripts/npm-package.mbtx build` compile the `wasm-gc` module and write `mermaid-wasm.core.js`; verify `mise run npm:build` writes it from a clean tree, and add the new built files to `apps/npm/.gitignore`.
- [ ] 2.3 Run all parity fixtures, the limits scenarios and the validation scenarios of `apps/npm/tests` against both entry points (design TEST-2); verify each WebAssembly result is equal to its oracle file and each validation error has the same path and message as the JavaScript entry point.
- [ ] 2.4 Add a Node.js test for the error of design RT-1, with WebAssembly garbage collection not available; verify the error names the missing feature and `@moonrockz/diagrams/mermaid`.
- [ ] 2.5 Update `apps/npm/README.md` with the new files and tasks; verify each named file and task exists.

## 3. Package and verify a fresh consumer

Bead: to be created after owner approval

Depends on group 2.

- [ ] 3.1 Add the export `./mermaid/wasm` and the new files to `apps/npm/package/package.json`, and set the budget of design BLD-2 in `scripts/test-npm-consumer.mbtx`; verify the pack check passes, and its script tests cover the new allow-list entries and the new budget.
- [ ] 3.2 Extend the fresh-consumer test of design TEST-2: the WebAssembly scenarios on the lowest Node.js 22 and on the pinned Node.js, the error on Node.js 20 with the JavaScript entry point still working there, and a render through both entry points in Chromium; verify `mise run test:npm-consumer` passes and fails when the WebAssembly module is missing.
- [ ] 3.3 Add a WebAssembly example to the strict TypeScript consumer; verify `mise run test:npm` type-checks and runs it.
- [ ] 3.4 Verify the CI job `npm package` and the Release dry run pass on the pull request with the new entry point.

## 4. Document the entry point and archive the change

Bead: to be created after owner approval

Depends on group 3.

- [ ] 4.1 Document the WebAssembly entry point in `apps/npm/package/README.md` and `docs/npm`: when to use it, the import, the lowest Node.js and browser versions of design RT-1 and the error on an older runtime; verify the example blocks agree with the example files (`mise run test:npm`).
- [ ] 4.2 Add the entry point to `CHANGELOG.md` under Unreleased; verify the text names the import path and the runtime requirement.
- [ ] 4.3 Archive the change with `mise exec -- openspec archive add-npm-wasm-entry`; verify `mise exec -- openspec validate --all --strict` passes and the main spec `openspec/specs/npm-package/spec.md` has the new requirements.

## Workflow follow-up

- Follow AGENTS.md and CONTRIBUTING.md for review, landing and tracker closure: close
  each story after its pull request merges, with the pull request and the merge SHA,
  and close the epic after the last story.
- The npm release with the new entry point (expected 0.2.0) is a separate pull request
  that the owner approves. Its merge publishes the package through the Release workflow.
