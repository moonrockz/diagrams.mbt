// The runtime of the generated entry points: plain data to JSON text, and the result
// envelope of an operation to a value or an error. See design DATA-3 and ERR-1 of the
// openspec change publish-npm-package.

/** A value that a caller gave does not agree with its declared type. */
export class DiagramsInputError extends TypeError {
  constructor(path, expected) {
    super(`${path}: expected ${expected}`);
    this.name = "DiagramsInputError";
    this.path = path;
    this.expected = expected;
  }
}

/** A text parameter. */
export function text(value, path) {
  if (typeof value !== "string") {
    throw new DiagramsInputError(path, "a string");
  }
  return value;
}

/**
 * The property of the object that stands for a number that is not finite in the JSON
 * text. JSON has no form for NaN and the infinities; a JSON value of the library can hold
 * them. The MoonBit decoder accepts the marker only where the type is a JSON value.
 */
const NON_FINITE = "$nonFinite";

function markNonFinite(key, value) {
  return typeof value === "number" && !Number.isFinite(value) ? { [NON_FINITE]: String(value) } : value;
}

function restoreNonFinite(key, value) {
  if (value !== null && typeof value === "object" && !Array.isArray(value)) {
    const keys = Object.keys(value);
    if (keys.length === 1 && keys[0] === NON_FINITE && typeof value[NON_FINITE] === "string") {
      return Number(value[NON_FINITE]);
    }
  }
  return value;
}

/**
 * A structured parameter as JSON text. The check refuses a value that JSON.stringify
 * would change without an error: a function, a symbol, a bigint, an object that is not a
 * plain object, a sparse array and a cycle. A property with the value undefined is
 * absent, as JSON.stringify writes it. A number that is not finite is marked; the decoder
 * refuses it where the type is not a JSON value.
 */
export function structured(value, path) {
  const state = { nonFinite: false };
  check(value, path, new Set(), state);
  return state.nonFinite ? JSON.stringify(value, markNonFinite) : JSON.stringify(value);
}

function check(value, path, open, state) {
  switch (typeof value) {
    case "string":
    case "boolean":
      return;
    case "number":
      if (!Number.isFinite(value)) {
        state.nonFinite = true;
      }
      return;
    case "object":
      break;
    default:
      throw new DiagramsInputError(path, "plain data");
  }
  if (value === null) {
    return;
  }
  if (open.has(value)) {
    throw new DiagramsInputError(path, "plain data without a cycle");
  }
  open.add(value);
  if (Array.isArray(value)) {
    for (let i = 0; i < value.length; i++) {
      if (!(i in value)) {
        throw new DiagramsInputError(`${path}[${i}]`, "a value");
      }
      check(value[i], `${path}[${i}]`, open, state);
    }
  } else {
    const prototype = Object.getPrototypeOf(value);
    if (prototype !== Object.prototype && prototype !== null) {
      throw new DiagramsInputError(path, "a plain object");
    }
    for (const [name, item] of Object.entries(value)) {
      if (item !== undefined) {
        check(item, `${path}.${name}`, open, state);
      }
    }
  }
  open.delete(value);
}

/** The value of an operation result, or the input error that it reports. */
export function call(result) {
  const envelope = result.includes(`"${NON_FINITE}"`) ? JSON.parse(result, restoreNonFinite) : JSON.parse(result);
  if ("error" in envelope) {
    throw new DiagramsInputError(envelope.error.path, envelope.error.expected);
  }
  return envelope.ok;
}
