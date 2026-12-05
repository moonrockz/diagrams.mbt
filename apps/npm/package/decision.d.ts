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

/** A session-local request identity. `session` is the owning session's `id`. */
export interface RequestId {
  readonly session: string;
  readonly ordinal: number;
}

/** One action request. `action` is consumer data and is never interpreted. */
export interface Request<A> {
  readonly id: RequestId;
  readonly action: A;
}

/** A missing handler and a failing handler are distinct outcomes. */
export type Failure =
  | { readonly kind: "MissingHandler"; readonly route: string }
  /** `error` is the original thrown value or rejection reason. */
  | { readonly kind: "HandlerFailed"; readonly message: string; readonly error: unknown };

export type Completion<R> =
  | { readonly kind: "Succeeded"; readonly value: R }
  | { readonly kind: "Failed"; readonly failure: Failure };

export type Input<C, R> =
  | { readonly kind: "Activate"; readonly command: C }
  | { readonly kind: "Complete"; readonly id: RequestId; readonly completion: Completion<R> }
  | { readonly kind: "Stop" };

/** What the consumer decider receives for an accepted input. */
export type Signal<C, A, R> =
  | { readonly kind: "Activation"; readonly command: C }
  | { readonly kind: "Success"; readonly request: Request<A>; readonly value: R }
  | { readonly kind: "Failure"; readonly request: Request<A>; readonly failure: Failure };

export type SessionRecord<C, E, A, R> =
  | { readonly kind: "Activated"; readonly command: C }
  | { readonly kind: "Emitted"; readonly event: E }
  | { readonly kind: "Requested"; readonly request: Request<A> }
  | { readonly kind: "Completed"; readonly request: Request<A>; readonly completion: Completion<R> }
  | { readonly kind: "Stopped" };

export type Limit = "Queue" | "Events" | "Steps";

/** Why an input caused no state transition and no action request. */
export type Rejection =
  | { readonly kind: "Closed" }
  | { readonly kind: "Duplicate"; readonly id: RequestId }
  | { readonly kind: "Unknown"; readonly id: RequestId }
  | { readonly kind: "Foreign"; readonly id: RequestId }
  | { readonly kind: "LimitReached"; readonly limit: Limit };

export type Transition<C, E, A, R> =
  | { readonly kind: "Applied"; readonly input: Input<C, R>; readonly records: readonly SessionRecord<C, E, A, R>[] }
  | { readonly kind: "Rejected"; readonly input: Input<C, R>; readonly rejection: Rejection };

export type SessionStatus =
  | { readonly kind: "Open" }
  | { readonly kind: "Stopped" }
  | { readonly kind: "Exhausted"; readonly limit: Limit }
  | { readonly kind: "Disposed" };

/** Session state: consumer state and protocol state, never view state. */
export interface Snapshot<S, A> {
  readonly session: string;
  readonly state: S;
  readonly pending: readonly Request<A>[];
  readonly issued: number;
  readonly stopped: boolean;
}

export interface SessionLimits {
  /** Waiting inputs; default 1024. */
  readonly queued?: number;
  /** Records of the session; default 100000. */
  readonly events?: number;
  /** Activations a progression policy may request; default 10000. */
  readonly steps?: number;
}

/**
 * Returns the success value, or a Promise of it. A throw or rejection becomes a
 * correlated `HandlerFailed` completion. Nothing is retried.
 */
export type Handler<A, R> = (request: Request<A>) => R | PromiseLike<R>;

/** Invokes only registered handlers; an unregistered route gives `MissingHandler`. */
export interface Dispatcher<A, R> {
  readonly route: (action: A) => string;
  readonly handlers: Readonly<Record<string, Handler<A, R>>>;
}

export interface Session<C, E, S, A, R> {
  /** Unique within this module instance. */
  readonly id: string;
  status(): SessionStatus;
  snapshot(): Snapshot<S, A>;
  log(): readonly SessionRecord<C, E, A, R>[];
  steps(): number;
  /**
   * Process one input and every input queued behind it, in order. During
   * dispatch (a reentrant call) the input is queued and the result is empty.
   */
  submit(input: Input<C, R>): readonly Transition<C, E, A, R>[];
  activate(command: C): readonly Transition<C, E, A, R>[];
  complete(id: RequestId, completion: Completion<R>): readonly Transition<C, E, A, R>[];
  /** Stops dispatch and later input; it does not cancel or undo running handlers. */
  stop(): readonly Transition<C, E, A, R>[];
  /** Fold records from the initial state without deciding or dispatching. */
  replay(records: readonly SessionRecord<C, E, A, R>[]): Snapshot<S, A>;
  /** Resolves once no handler Promise of this session is outstanding. */
  idle(): Promise<void>;
  /** Idempotent. Later input is rejected as `Closed`; late Promise results are dropped. */
  dispose(): void;
}

/** The default progression policy: request no activation and wait for caller input. */
export declare function waitForInput(): readonly never[];

export declare function createSession<C, E, S, A, R>(options: {
  readonly decider: Decider<Signal<C, A, R>, E, S>;
  /** The registered action policy: requests for an activation, given the state after its events. */
  readonly actions?: (command: C, state: S) => readonly A[];
  /** Further activations after each transition; defaults to `waitForInput`. */
  readonly progression?: (state: S, records: readonly SessionRecord<C, E, A, R>[]) => readonly C[];
  /** Without a dispatcher, the caller completes requests with `complete`. */
  readonly dispatcher?: Dispatcher<A, R>;
  readonly limits?: SessionLimits;
  readonly label?: string;
}): Session<C, E, S, A, R>;
