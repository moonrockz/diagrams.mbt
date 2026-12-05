/** A value that a caller gave does not agree with its declared type. */
export declare class DiagramsInputError extends TypeError {
  /** The path of the first incorrect value, for example `options.stateLimits.states`. */
  readonly path: string;
  /** The form that the operation expected at that path. */
  readonly expected: string;
  constructor(path: string, expected: string);
}
