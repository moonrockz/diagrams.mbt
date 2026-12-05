# @moonrockz/diagrams

Read, edit, print, convert and render Mermaid diagrams in JavaScript and
TypeScript. The package is the [diagrams.mbt](https://github.com/moonrockz/diagrams.mbt)
MoonBit library compiled to an ES module. It needs no browser and no DOM, and it has
no dependencies.

> **Experimental (0.x).** The API can change in any minor release.

## Install

```shell
npm install @moonrockz/diagrams
```

The package is ES modules only and needs Node.js 20 or later, or a browser with ES
module support. TypeScript types are included.

The package
[`@moonrockz/diagrams-wasm`](https://www.npmjs.com/package/@moonrockz/diagrams-wasm)
has the same functions, types and version, compiled to WebAssembly. It is smaller and
faster, and it needs Node.js 24 or later or a current browser. Use one of the two
packages in a program.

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

`renderSvg` accepts flowchart and graph, sequence, state, ZenUML,
`architecture-beta` and `swimlane-beta` diagrams. The options are `mode`
(`{ kind: "Adaptive" }`, the default, or `{ kind: "Fixed", value: "Light" | "Dark" }`)
and `idPrefix` for the IDs in the SVG.

## Read the diagnostics

An error in the diagram source is never an exception. Each result has
`diagnostics`, and each diagnostic has a stable `code` from the code lists of the
package.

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

`readDiagram` gives a typed syntax tree for each family. A tree is plain data: change
it with ordinary object spreads and give it to `printDiagram`.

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

## Convert a tree to a diagram model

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

The converters are `toState`, `toFlowchart`, `toSequence`, `toSwimlane`,
`toZenumlSequence` and `toArchitecture`.

## Limits and input errors

Each limits object is partial. An incorrect value throws `DiagramsInputError`, a
`TypeError` with the `path` of the first incorrect value and the form that the
operation `expected`.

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

## Values

Every value is plain data that survives `JSON.stringify` and `JSON.parse`:

- A struct is an object with camel-case properties. An absent optional value has no
  property.
- An enum whose alternatives have no data is a string, such as `"Error"`.
- Any other enum value is an object with a `kind` that names the alternative, such as
  `{ kind: "Transition", source: "A", target: "B" }`. TypeScript narrows the type
  from `kind`.
- The types of each MoonBit package are in a namespace, such as `StateAst.Diagram` or
  `Limits.StateLimits`.

## License

Apache-2.0. The `NOTICE` file lists the third-party code and data in the compiled
module.
