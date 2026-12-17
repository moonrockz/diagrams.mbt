# Tasks

## 1. Open, edit and render the issue delivery journey

Bead: diagrams-6xo.1

- [x] 1.1 Put the seven-task example from the design in `tests/journey-acceptance/`. Start with a failing case that reads it, changes one score, prints, reopens and draws it.
- [x] 1.2 Add the immutable journey model, syntax trees and journey layout to the public manifest. Wire the reader, printer, converter and SVG renderer through the common entry points.
- [x] 1.3 Handle exhaustive matches, including observation and projection. Check unsupported operations explicitly. Prove that the example keeps all three sections, both actors and the last task label.
- [x] 1.4 Verify the example in light and dark themes and compare repeated SVG bytes. Document the consumer example and the new public variants.

## 2. Correct invalid input without losing the source

Bead: diagrams-6xo.2

- [x] 2.1 Cover CRLF, comments, unnamed opening tasks, repeated names, score boundaries, missing and multiple actors and malformed fields. Check exact source recovery and stable canonical printing.
- [x] 2.2 Check bounds during reading, conversion and SVG output. Test just below, at and above each limit. Verify literal label escaping and diagnostics without partial output.
- [x] 2.3 Exercise the typed constructor without Mermaid and compare the result with the parsed model. Check layout bounds and legibility for the long verification label.
- [x] 2.4 Run `mise run test:surface-consumer`, `mise run format` and `mise run check`. Record four-target results and the revision. Confirm old diagram examples still pass.

## Workflow follow-up

Follow AGENTS.md and CONTRIBUTING.md for review, archive and tracker closure.

## Verification

Tested the working changes on `392e3a94b04d9879b9bba065497fa1d61ebaf672`.
The first failing acceptance case became the edit, reopen and render test.
Two more failing checks located a separator diagnostic at the start of a
line and found that a task edited to start with a reserved heading could
change meaning when reopened. Both pass after the fixes.

A fresh consumer imported all 82 declared packages on wasm, wasm-gc, JS
and native. A separate consumer ran the README example and generated SVG
for the seven tasks in both themes. Both drawings rendered in librsvg.
The shared task displays both actors and the long final label fits.

On Linux, `mise run test:surface-consumer`, `mise run format` and
`mise run check` passed. The final run passed all 1,123 tests on each of
wasm, wasm-gc and JS, and 1,134 on native, including the existing diagram
examples. The script tests and all four builds passed.
