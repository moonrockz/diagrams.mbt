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
