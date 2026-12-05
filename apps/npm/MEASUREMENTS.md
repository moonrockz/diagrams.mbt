# Measurements: npm package, state family

Change: `publish-npm-package`, task 1.6. Date: 2026-12-05. These are measurements on
one host. They test the assumptions of designs PKG-2, DATA-3 and BLD-1; they are not
performance promises.

## Environment

| Item | Value |
| --- | --- |
| Host | Intel Core i9-9980HK, Linux 7.2 |
| MoonBit | `moon 0.1.20261126` |
| Node.js | 24.14.1 (mise), npm 11.11.0 |
| Entry point | `@moonrockz/diagrams/mermaid` with `readDiagram`, `printDiagram`, `toState` and `renderSvg` |

## Size

Commands: `mise run npm:build`, then in `apps/npm/package`
`npm pack --dry-run --json` and `gzip -9 -c mermaid.core.js | wc -c`.

| File | Bytes |
| --- | --- |
| `mermaid.core.js` (release build) | 9,167,524 |
| `mermaid.core.js` after `gzip -9` | 1,146,200 |
| `mermaid.d.ts` | 19,749 |
| `mermaid.js` and `runtime.js` | 3,340 |
| Packed tarball | 1,144,100 |

The tarball is below the budget of 2 MB in design BLD-1, so the build needs no
minifier.

Most of the module is the renderer. By the attribution of the top-level definitions
to their packages, the architecture icon assets are about 3.4 MB, the SVG layouts that
`render_svg` dispatches to (swimlane, BPMN, railroad, architecture, data tree and
others) more than 1 MB, and the Mermaid swimlane named entities 0.6 MB.

## A second entry point with only `render_svg`

Command: a temporary package `apps/npm/render-only` with the same `moon.pkg` as
`apps/npm/mermaid` and one export that calls `@codec.mermaid__render_svg`, then
`moon build --target js --release apps/npm/render-only` and `gzip -9`. The package
was removed after the measurement.

| Module | Bytes | After `gzip -9` |
| --- | --- | --- |
| `render-only.js` | 8,735,976 | 1,111,629 |
| `mermaid.core.js` (four operations) | 9,167,524 | 1,146,200 |

Read, print and convert add about 0.43 MB (35 KB after gzip) to the renderer.
An entry point is cheap when it does not render. Each entry point that renders carries
its own copy of the renderer, about 1.1 MB after gzip, because two entry points do not
share compiled code (design PKG-2). Version 0.1.0 has one entry point that renders, so
the assumption of PKG-2 holds. A later change that adds a second format with
`renderSvg` must share the renderer or raise the budget; PKG-2 records this.

## The JSON step against the read operation

Design DATA-3 accepts the JSON step when it takes less time than the read operation.

MoonBit side, command `moon bench --target js -p moonrockz/diagrams-npm/codec`
(`apps/npm/codec/measure_test.mbt`), mean of 10 samples:

| Source | `read_diagram` | Encode and stringify the read result | Parse and decode the tree |
| --- | --- | --- | --- |
| Largest state corpus source, `docs/020.mmd`, 510 characters | 166.7 µs | 57.8 µs | 62.1 µs |
| A chain of 1000 transitions, 28,704 characters | 212.2 ms | 5.9 ms | 5.6 ms |

JavaScript side, commands `mise run npm:build` and
`mise exec -- node apps/npm/tests/measure.mjs`, median:

| Source | `readDiagram` of the module | `JSON.parse` of its result | Check and `JSON.stringify` of the tree |
| --- | --- | --- | --- |
| `docs/020.mmd` (result 4,489 characters) | 0.250 ms | 0.022 ms | 0.034 ms |
| Chain of 1000 transitions (result 296,420 characters) | 224.5 ms | 1.5 ms | 2.6 ms |

For the largest corpus source, the JSON step of a read (encode, stringify and
`JSON.parse`) is about 80 µs against a read of 167 µs. For the chain it is about 7 ms
against 212 ms. The step is below the read in both cases, so DATA-3 stands. The share
falls as a source grows: the codec time grows with the size of the result, and the
read time grows faster than the source.

# Measurements: the WebAssembly entry point

The owner later chose a separate package for the WebAssembly build,
`@moonrockz/diagrams-wasm` (design PKG-W). The file that this section calls
`mermaid-wasm.core.js` is now `apps/npm/package-wasm/mermaid.core.js`, with the same
content; the measurement scripts use the new paths. The packed package is 922,356 bytes.

Change: `add-npm-wasm-entry`, task 1.4 (design MEAS-1). Date: 2026-12-05. Same host as
above, `moon 0.1.20261126`, Binaryen `wasm-opt` 126. The build is `mise run npm:build`:
the entry package `apps/npm/mermaid` for `wasm-gc` with `use-js-builtin-string` and
`-no-block-params`, then `wasm-opt` with the flags of `wasm_opt_flags` in
`scripts/npm-package.mbtx`. All 26 functions of the entry point are in the module. The
tables compare three forms of the module in the package; the owner chose the gzip of the
module as base64 (design MEAS-1), which is the form that the build writes now.

## Parity

`mise run test:npm` runs the 375 Node.js tests once for each entry point. All 375 pass
for `mermaid-wasm` on Node.js 24.14.1 and 26.13.1: each parity fixture of the six
Mermaid families, the limits, the validation errors and the code lists. No difference
from the oracle was found.

## Size

Command: `node apps/npm/tests/measure-wasm.mjs` (gzip by `zlib` at level 9). The packed
tarball is `npm pack --dry-run --json` of a copy of `apps/npm/package` with the new
files in `files`.

| File | Bytes | After gzip -9 |
| --- | --- | --- |
| `mermaid.core.js` (JavaScript, for comparison) | 9,281,228 | 1,146,571 |
| `mermaid.wasm` from `moon build`, before `wasm-opt` | 3,724,858 | 1,110,498 |
| `mermaid.wasm` after `wasm-opt` | 3,133,593 | 895,737 |
| `mermaid-wasm.core.js`, module as base64 (design LOAD-1) | 4,180,955 | 1,274,393 |
| `mermaid-wasm.core.js`, gzip of the module as base64 (prototype) | 1,197,142 | 896,703 |

| Tarball | Bytes |
| --- | --- |
| Today, JavaScript entry point only | 1,169,939 |
| With the module as base64 | 2,445,469 |
| With the module as a separate `.wasm` file | 2,067,628 |

Of the module, 2.18 MB is the import section: 8,319 string constants (icon SVG text,
license text, names) that the module imports from `"_"` as JS strings. `wasm-opt` does
not change them. The code section was 1.34 MB before `wasm-opt`.

`wasm-opt` variants on the module before optimization (Binaryen 126; raw, gzip -9 by the
`gzip` command):

| Flags | Bytes | After gzip -9 |
| --- | --- | --- |
| none | 3,724,858 | 1,110,498 |
| `-Os` | 3,331,220 | 980,761 |
| `-O3` | 3,365,632 | 987,436 |
| `--closed-world -O3` | 3,227,980 | 925,149 |
| `--closed-world -O3 --converge` | 3,165,333 | 897,434 |
| `--closed-world -Os --converge --strip-producers` | 3,151,646 | 896,633 |
| `--closed-world -O3 -tnh` | 3,203,010 | 920,552 |
| features of the module only, `--closed-world -O3 --converge` | 3,145,725 | 895,899 |
| the same, with the MoonBit link flag `-no-block-params` | 3,133,593 | 892,538 |

`-all` lets `wasm-opt` write exact heap types (custom descriptors proposal), which Node.js
26 refuses, so the build names the features of the module. `-tnh` (traps never happen)
gives no gain and can change the behavior of a MoonBit abort, so the build does not use
it.

## Time

Node.js, command `node apps/npm/tests/measure-wasm.mjs` on Node.js 24.14.1. The first
result is the median of 10 new processes, from the start of the import to the result of
`renderSvg` for a small state diagram. The operations are the median of up to 1000 calls
in one process.

| From process start to the first result | Time |
| --- | --- |
| JavaScript entry point | 156.1 ms |
| WebAssembly entry point, module as base64 | 83.9 ms |
| WebAssembly module from a separate file (`fs` and `WebAssembly.compile`) | 66.8 ms |
| WebAssembly entry point, gzip of the module as base64 (prototype, median of 9) | 121.9 ms |

| Source | Operation | JavaScript | WebAssembly | WebAssembly / JavaScript |
| --- | --- | --- | --- | --- |
| `docs/020.mmd`, largest state fixture | `readDiagram` | 0.29 ms | 0.21 ms | 0.71 |
| `docs/020.mmd` | `printDiagram` | 0.26 ms | 0.21 ms | 0.80 |
| `docs/020.mmd` | `toState` | 0.46 ms | 0.31 ms | 0.68 |
| `docs/020.mmd` | `renderSvg` | 3.95 ms | 2.64 ms | 0.67 |
| Chain of 1000 transitions | `readDiagram` | 232.6 ms | 98.4 ms | 0.42 |
| Chain of 1000 transitions | `printDiagram` | 206.3 ms | 89.4 ms | 0.43 |
| Chain of 1000 transitions | `toState` | 262.4 ms | 105.0 ms | 0.40 |
| Chain of 1000 transitions | `renderSvg` | 510.4 ms | 214.2 ms | 0.42 |

Chromium 156.0.8078.4 (Playwright 1.64.1), command
`node apps/npm/tests/measure-wasm-browser.mjs`. Each run is a new browser context, median
of 5 runs; the render is the median of 30 calls.

| Variant | First result | `renderSvg` of `docs/020.mmd` |
| --- | --- | --- |
| JavaScript entry point | 253.3 ms | 7.50 ms |
| WebAssembly entry point, module as base64 | 131.1 ms | 4.00 ms |
| WebAssembly module from a separate file (`compileStreaming`) | 105.9 ms | 3.90 ms |
| WebAssembly entry point, gzip of the module as base64 (prototype, `DecompressionStream`) | 96.1 ms | 3.80 ms |

The prototype replaces the base64 text of `mermaid-wasm.core.js` with the base64 text of
the gzip of the module, and unpacks it with `DecompressionStream("gzip")` before
`WebAssembly.compile`. In Chromium it is the fastest embedded form, because the browser
parses a JavaScript module of 1.2 MB instead of 4.2 MB; in Node.js the unpack makes it
slower than the plain base64 form.

## Runtime support

| Runtime | WebAssembly GC | JS String Builtins | Imported string constants | Result |
| --- | --- | --- | --- | --- |
| Node.js 20.20.2 (V8 11.3) | no | no | no | The import fails with the error that names WebAssembly garbage collection |
| Node.js 22.23.5 (V8 12.4) | yes | yes | no | Correct results, but the optimizing compiler crashes the process (segmentation fault) after a few hundred calls of `printDiagram`, `toState` or `renderSvg`; with `--liftoff-only` or `--no-wasm-opt` it does not crash. The import now fails with the error that names the imported string constants |
| Node.js 24.14.1 (V8 13.6) | yes | yes | yes | Correct; 3000 calls of each operation |
| Node.js 26.13.1 | yes | yes | yes | Correct; 375 tests and 3000 calls of each operation |
| Chromium 156 | yes | yes | yes | Correct; 2000 read and print calls |
| Firefox 157 | yes | yes | yes | Correct; 2000 read and print calls |
| WebKit (Safari) | not measured | | | Playwright WebKit does not start on this host |

There is no JavaScript fallback for the JS String Builtins: `fromCharCodeArray` reads a
WebAssembly GC array, which JavaScript code cannot read. The fallback functions of design
STR-1 are therefore not possible.

## The chosen form

After the owner decision, `mise run npm:build` writes `mermaid-wasm.core.js` with the gzip
of the module (`moonbitlang/core/compress/gzip`, level 9) as base64. Measured with the same
commands:

| Measurement | Value |
| --- | --- |
| `mermaid-wasm.core.js` | 1,200,674 bytes, 899,682 after gzip -9 |
| First result, Node.js 24.14.1 | 124.3 ms (JavaScript entry point 155.6 ms) |
| First result, Chromium 156 | 97.9 ms (JavaScript entry point 256.1 ms) |
| `renderSvg` of `docs/020.mmd`, Chromium 156 | 3.80 ms (JavaScript entry point 7.20 ms) |
| Node.js tests through the WebAssembly entry point | 375 of 375 pass |
