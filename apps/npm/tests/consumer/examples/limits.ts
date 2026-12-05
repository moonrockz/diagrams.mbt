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
