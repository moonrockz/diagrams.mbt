---
title: JavaScript values
summary: The form of the values of @moonrockz/diagrams, and how they map to the MoonBit types.
order: 2
---
# JavaScript values

Each value that an operation accepts or returns is plain data: a string, a number, a
boolean, an array or a plain object. A value survives `JSON.stringify` and
`JSON.parse`, and an operation accepts the parsed copy as it accepts the original. The
generator writes the types from the MoonBit interfaces, so the TypeScript types and
the MoonBit types cannot disagree.

| MoonBit | JavaScript and TypeScript |
| --- | --- |
| `String`, `Char` | `string` |
| `Int`, `Double` | `number`. An `Int` input must be an integer in the 32-bit signed range. |
| `Bool` | `boolean` |
| `Array`, `ReadOnlyArray`, `ArrayView` | `readonly T[]` |
| `T?` as a field | An optional property. An absent value has no property; on input, a missing property, `null` and `undefined` are absent. |
| `T?` as an array element | `T \| null` |
| Tuple | A tuple, such as `readonly [string, JsonValue]` |
| Struct | An object with the fields in camel case: `front_matter` is `frontMatter` |
| Enum without data | A string literal union, such as `"Error" \| "Warning" \| "Info"` |
| Enum with data | An object with `kind`, the name of the alternative, and its data: labelled data as properties, one positional value as `value`, several as `values` |
| `Json` | `JsonValue` |

All alternatives of one enum are objects, or all are strings, so a caller can test
`value.kind` and TypeScript narrows the type:

```ts
type StatementKind =
  | { readonly kind: "Transition"; readonly source: string; readonly target: string; readonly label?: string }
  | { readonly kind: "Direction"; readonly value: string }
  | { readonly kind: "EndComposite" };
```

## Names

Function and property names are camel case. A `kind` value is the name of the MoonBit
constructor without change. The types of each MoonBit package are in a namespace named
after the package: `StateAst.Diagram`, `Flowchart.Flowchart`, `Limits.StateLimits`.

## Limits

A limits object is partial: each limit that it does not give has the library default.
The types show it as `Partial<Limits.StateLimits>` in an options object.

## Input errors

An operation checks each value before it uses it. For an incorrect value it throws
`DiagramsInputError`, a subclass of `TypeError`, with `path`, such as
`parsedDiagram.value.statements[3].kind.kind`, and `expected`, such as the permitted
alternatives. It does not return a partial result, and the next call is not affected.
A function, a `Map`, a class instance, a sparse array or a cycle is not plain data.

## Numbers that are not finite

A `JsonValue` in node metadata can hold `NaN` or an infinity, for example from
`label: .nan` in Mermaid metadata. The package returns it as a JavaScript number and
accepts it again. Everywhere else a number must be finite.
