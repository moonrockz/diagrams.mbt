import { readDiagram, stateDiagnosticCodes } from "@moonrockz/diagrams/mermaid";

const { diagnostics } = readDiagram("stateDiagram-v2\n    A --> \n");

for (const diagnostic of diagnostics) {
  // Offsets count UTF-16 code units, as JavaScript string indexes do.
  const at = diagnostic.span ? `${diagnostic.span.start.line}:${diagnostic.span.start.column}` : "-";
  console.log(diagnostic.severity, diagnostic.code, at, diagnostic.message);
  console.log(stateDiagnosticCodes.includes(diagnostic.code)); // true
}
