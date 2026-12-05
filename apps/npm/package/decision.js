// Pure host-function adapter for the shared Decider contract. Effects are explicit.
export function createDecider({ initial, decide, evolve }) {
  if (typeof decide !== "function" || typeof evolve !== "function") {
    throw new TypeError("decide and evolve must be functions");
  }
  const replay = (state, events) => {
    for (const event of events) state = evolve(state, event);
    return state;
  };
  return Object.freeze({
    initial,
    replay,
    handle(state, command) {
      const events = Object.freeze(Array.from(decide(command, state)));
      return Object.freeze({ events, state: replay(state, events) });
    },
  });
}
