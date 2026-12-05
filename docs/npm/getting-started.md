---
title: JavaScript quick start
summary: Install @moonrockz/diagrams from npm and read, edit, print, convert and render Mermaid diagrams.
order: 1
---
# JavaScript quick start

The npm package `@moonrockz/diagrams` is the diagrams.mbt library compiled to an ES
module. It reads Mermaid source into typed syntax trees, prints a tree back to source,
converts a tree to a diagram model and renders source to standalone SVG. It needs no
browser and no DOM, and it has no dependencies.

> The package is experimental (0.x). Its API can change in any minor release.

## Install

```shell
npm install @moonrockz/diagrams
```

The package needs Node.js 20 or later, or a browser with ES module support. It has
ES modules only; Node.js 22 and later can also load it with `require`. TypeScript
types are included.

| Import | Contents |
| --- | --- |
| `@moonrockz/diagrams` | `version`, the package version; `libraryVersion`, the version of diagrams.mbt that it is compiled from; and `DiagramsInputError` |
| `@moonrockz/diagrams/mermaid` | The Mermaid operations, their types and the diagnostic code lists |

The package `@moonrockz/diagrams-wasm` has the same functions and types, compiled to
WebAssembly, for Node.js 24 or later and current browsers. See
[JavaScript with WebAssembly](webassembly.md).

## Render a diagram

<!-- example: render.ts -->
```ts
import { renderSvg } from "@moonrockz/diagrams/mermaid";

const result = renderSvg(`flowchart TD
  A[Start] --> B{Ready?}
  B -->|Yes| C[Render]
  B -->|No| D[Wait]
`);

if (result.output !== undefined) {
  console.log(result.output.slice(0, 4)); // <svg
}
```

## Read the diagnostics

A diagram error is never an exception; it is a diagnostic in the result. A
diagnostic has a stable `code`, a `severity`, a `message` and an optional `span`.
Positions count UTF-16 code units, so `span.start.offset` is a JavaScript string
index.

<!-- example: diagnostics.ts -->
```ts
import { readDiagram, stateDiagnosticCodes } from "@moonrockz/diagrams/mermaid";

const { diagnostics } = readDiagram("stateDiagram-v2\n    A --> \n");

for (const diagnostic of diagnostics) {
  // Offsets count UTF-16 code units, as JavaScript string indexes do.
  const at = diagnostic.span ? `${diagnostic.span.start.line}:${diagnostic.span.start.column}` : "-";
  console.log(diagnostic.severity, diagnostic.code, at, diagnostic.message);
  console.log(stateDiagnosticCodes.includes(diagnostic.code)); // true
}
```

## Edit a diagram and print it

<!-- example: edit.ts -->
```ts
import { printDiagram, readDiagram, type StateAst } from "@moonrockz/diagrams/mermaid";

const read = readDiagram("stateDiagram-v2\n    [*] --> Idle\n    Idle --> Busy : start\n");

if (read.ast?.kind === "State") {
  const statements = read.ast.value.statements.map((statement): StateAst.Statement => {
    const kind = statement.kind;
    // `kind` narrows the statement to the transition alternative.
    if (kind.kind === "Transition" && kind.label === "start") {
      return { ...statement, kind: { ...kind, label: "begin" } };
    }
    return statement;
  });
  const printed = printDiagram({ kind: "State", value: { ...read.ast.value, statements } });
  console.log(printed.output); // ... Idle --> Busy : begin
}
```

## Convert a tree to a model

<!-- example: convert.ts -->
```ts
import { readDiagram, toFlowchart } from "@moonrockz/diagrams/mermaid";

const read = readDiagram("flowchart LR\n    A[Order] --> B[Pay] --> C[Ship]\n");

if (read.ast?.kind === "Flowchart") {
  const { flowchart, diagnostics } = toFlowchart(read.ast.value, { id: "orders" });
  console.log(diagnostics.length); // 0
  for (const node of flowchart?.nodes ?? []) {
    console.log(node.id, node.label);
  }
}
```

## Limits and input errors

<!-- example: limits.ts -->
```ts
import { DiagramsInputError, readDiagram } from "@moonrockz/diagrams/mermaid";

const source = "stateDiagram-v2\n    [*] --> A\n    A --> B\n    B --> C\n";

// A limit that the options object does not give keeps the library default.
const limited = readDiagram(source, { stateLimits: { transitions: 1 } });
console.log(limited.diagnostics.map((diagnostic) => diagnostic.code));

try {
  readDiagram(source, { stateLimits: { transitions: 1.5 } });
} catch (error) {
  if (error instanceof DiagramsInputError) {
    console.log(error.path); // options.stateLimits.transitions
  }
}
```

## Operations

| Function | Input | Result |
| --- | --- | --- |
| `readDiagram(source, options?)` | Source text; `limits`, `stateLimits`, `zenumlLimits`, `architectureLimits` | The lossless tree, the typed tree of the family, diagnostics |
| `printDiagram(parsedDiagram, options?)` | A typed tree of any family; the same limits | Source text or diagnostics |
| `read(source)` and `print(diagram)` | Sequence source, a sequence tree | The sequence tree, source text |
| `toState`, `toFlowchart`, `toSequence`, `toSwimlane`, `toZenumlSequence`, `toArchitecture` | A typed tree; limits and `id` | The diagram model and diagnostics |
| `renderSvg(source, options?)` | Source text; `mode` and `idPrefix` | SVG text, media type, diagnostics |

The [value contract](values.md) describes the form of each value.
