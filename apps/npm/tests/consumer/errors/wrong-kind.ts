// This file must not compile: "Gantt" is not an alternative of ParsedDiagram.
import { printDiagram } from "@moonrockz/diagrams/mermaid";

printDiagram({ kind: "Gantt", value: { statements: [] } });
