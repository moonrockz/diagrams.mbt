export interface Decider<C, E, S> {
  readonly initial: S;
  handle(state: S, command: C): { readonly events: readonly E[]; readonly state: S };
  replay(state: S, events: readonly E[]): S;
}

/** Functions must be pure; state and event values are owned by the consumer. */
export declare function createDecider<C, E, S>(options: {
  readonly initial: S;
  readonly decide: (command: C, state: S) => readonly E[];
  readonly evolve: (state: S, event: E) => S;
}): Decider<C, E, S>;
