import { renderSvg } from "@moonrockz/diagrams/mermaid";

const result = renderSvg(`flowchart TD
  A[Start] --> B{Ready?}
  B -->|Yes| C[Render]
  B -->|No| D[Wait]
`);

if (result.output !== undefined) {
  console.log(result.output.slice(0, 4)); // <svg
}
