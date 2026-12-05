// Host callbacks drive the shared MoonBit cursor one observation at a time.
// Control from a callback takes effect before the next observation is read.
export function walkWith(api, source, consume, options) {
  if (typeof consume !== "function") throw new TypeError("consume must be a function");
  const opened = api.openTraversal(source, options);
  if (opened.error !== undefined) return "Failed";
  const session = opened.session;
  try {
    let control = "Continue";
    for (;;) {
      const step = api.nextTraversal(session, { control });
      if (step.error !== undefined) throw new Error(step.error);
      if (step.observation === undefined) return step.outcome;
      control = consume(step.observation) ?? "Continue";
      if (control !== "Continue" && control !== "SkipChildren" && control !== "Stop") {
        throw new TypeError("consume must return Continue, SkipChildren, Stop, or undefined");
      }
    }
  } finally {
    // Completion, stop, a callback exception and a limit all release the session.
    api.closeTraversal(session);
  }
}

// Host policies map each entered element to partial override data. The
// overrides of the first policy come first, so later policies win per property.
export function overridesWith(api, source, policies) {
  if (!Array.isArray(policies) || policies.some(p => typeof p !== "function")) {
    throw new TypeError("policies must be an array of functions");
  }
  const collected = policies.map(() => []);
  const outcome = walkWith(api, source, observation => {
    if (observation.phase !== "Enter") return "Continue";
    for (let i = 0; i < policies.length; ++i) {
      const result = policies[i](observation);
      if (result === undefined || result === null) continue;
      for (const value of Array.isArray(result) ? result : [result]) {
        collected[i].push({ ...value, ordinal: observation.ordinal });
      }
    }
    return "Continue";
  });
  if (outcome !== "Completed") throw new Error(`The traversal for the policies ended with ${outcome}`);
  return collected.flat();
}

export function renderWith(api, source, policies, options) {
  const overrides = overridesWith(api, source, policies);
  return api.renderProjection(source, { ...options, overrides: [...(options?.overrides ?? []), ...overrides] });
}

export function projectWith(api, source, policies, options) {
  const overrides = overridesWith(api, source, policies);
  return api.projectView(source, { ...options, overrides: [...(options?.overrides ?? []), ...overrides] });
}
