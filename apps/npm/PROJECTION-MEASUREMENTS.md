# Flowchart traversal and projection measurements

Measured on 2026-12-05 for task group 1 of `add-reactive-diagram-projections`,
built on merged #66 (`a0517357528bf84b47a3f7cc812a1c26315fecf0`). These are local
development measurements, not runtime guarantees. The reported sample ran
after the repository check finished. Earlier samples during compilation varied
substantially; repeat measurements on an idle machine for release decisions.

Reproduce from the repository root:

```sh
mise run measure:projection
```

The task builds both entry points with the pinned #66 pipeline, then runs
`moonx scripts/npm-projection.mbtx`. To measure already-built artifacts, use
`mise exec -- moonx scripts/npm-projection.mbtx`. The Node harness is
[`tests/measure-projection.mjs`](tests/measure-projection.mjs).

The fixtures have 10 and 500 independent labeled nodes, with no edges or nested
containers. Both produce identical observations and SVG byte sizes. An initial
1,000-node render returns `flowchart/layout-limit` (`Legibility search limit
exceeded`) under the existing renderer defaults; 500 nodes fits those limits.
The observation API can traverse the larger fixture, but this table compares a
fixture that completes the entire path in both builds.

- Open/close includes source parsing, conversion and construction of the tree.
- Per-event and Batch-256 start with an open cursor, excluding parsing. They
  include traversal, generated JSON envelopes, boundary calls, host decoding and
  collecting observations. Their difference estimates the opportunity to reduce
  crossing overhead; neither is a measurement of the crossing instruction alone.
- Host JSON times one stringify/parse round trip of the collected observations.
  JSON bytes are the UTF-8 size of that array, excluding per-call envelopes.
- Projection/SVG includes parsing, logical projection, layout, status-color
  resolution, SVG construction and transport. It applies `Failed` to the first
  node. SVG bytes are the UTF-8 size of the standalone result.
- Heap delta compares V8 `heapUsed` after forced GC before and after 200
  open/read-eight/close cycles, following 20 warmups. It includes Wasm-GC objects,
  excludes non-heap resident memory, and can be negative due to collection of
  other objects. It does not prove the absence of a leak. The parity suite also
  runs 1,030 callback failures to detect exhaustion of the 1,024-session registry.

Node v24.14.1; linux x64; Intel(R) Core(TM) i9-9980HK CPU @ 2.40GHz
Medians of 9 runs after 3 warmups; milliseconds. Independent nodes; no edges.
| Build | Nodes | Open/close ms | Per-event ms | Batch-256 ms | Host JSON ms | Projection/SVG ms | Events | JSON bytes | SVG bytes | Heap delta bytes |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| mermaid | 10 | 0.512 | 1.117 | 0.448 | 0.081 | 6.177 | 22 | 9225 | 13436 | -450856 |
| mermaid | 500 | 4.579 | 20.787 | 15.804 | 4.147 | 84.067 | 1002 | 475393 | 391107 | -1174208 |
| mermaid-wasm | 10 | 0.182 | 0.564 | 0.257 | 0.081 | 1.935 | 22 | 9225 | 13436 | -5168 |
| mermaid-wasm | 500 | 3.651 | 11.753 | 9.195 | 4.207 | 49.008 | 1002 | 475393 | 391107 | 5608 |
Heap delta is an observational V8 heap measurement, including Wasm-GC objects; it is not RSS or a leak bound. Projection includes parse, logical projection, layout, SVG and serialization. Traversal includes payload serialization and host array collection. Host JSON is stringify/parse of the collected observations, not isolated generated-codec time. Batching cannot prune within a returned batch.

The initial result supports retaining both transport paths: per-observation
control for interactive pruning and bounded batches for observational consumers.
Full projection is the reference implementation. It is deliberately separate
from deciding whether to dispatch an action. See the
[rendering and action examples](../../docs/npm/projections.md).
