import { readDiagram, toFlowchart } from "@moonrockz/diagrams/mermaid";

const read = readDiagram("flowchart LR\n    A[Order] --> B[Pay] --> C[Ship]\n");

if (read.ast?.kind === "Flowchart") {
  const { flowchart, diagnostics } = toFlowchart(read.ast.value, { id: "orders" });
  console.log(diagnostics.length); // 0
  for (const node of flowchart?.nodes ?? []) {
    console.log(node.id, node.label);
  }
}
