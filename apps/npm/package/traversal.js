// Host callbacks drive the shared MoonBit cursor one observation at a time.
export function walkFlowchartWith(api, source, consume, options) {
  if (typeof consume !== "function") throw new TypeError("consume must be a function");
  const opened = api.openFlowchartTraversal(source, options);
  if (opened.error !== undefined) return "Failed";
  const session = opened.session;
  try {
    let control = "Continue";
    for (;;) {
      const step = api.nextTraversal(session, { control });
      if (step.error !== undefined) throw new Error(step.error);
      if (step.observation === undefined) return step.outcome;
      control = consume(step.observation) ?? "Continue";
      if (!["Continue", "SkipChildren", "Stop"].includes(control)) {
        throw new TypeError("consume must return Continue, SkipChildren, Stop, or undefined");
      }
    }
  } finally {
    api.closeTraversal(session);
  }
}
