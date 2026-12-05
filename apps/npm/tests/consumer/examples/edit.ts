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
