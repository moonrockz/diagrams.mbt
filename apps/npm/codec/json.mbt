///|
/// Support for the generated codecs of `binding.generated.mbt`.
///
/// The codecs convert between library values and the plain-data JSON form of the npm
/// package (openspec change publish-npm-package, design DATA-1). An encoder cannot
/// fail. A decoder checks each value and raises `DecodeError` with the path of the
/// first value that does not agree and the form that it expected.

///|
/// The location of a value in the input of an operation. A path is rendered only
/// for an error, so a decoder does not build strings for correct input.
pub(all) enum Path {
  Root(String)
  Field(Path, String)
  Index(Path, Int32)
}

///|
/// The path in JavaScript notation, for example `options.stateLimits.states` or
/// `diagram.statements[3].kind`.
pub fn Path::render(self : Path) -> String {
  match self {
    Root(name) => name
    Field(parent, name) => "\{parent.render()}.\{name}"
    Index(parent, index) => "\{parent.render()}[\{index}]"
  }
}

///|
/// An input value that does not agree with its declared type.
pub suberror DecodeError {
  DecodeError(path~ : Path, expected~ : String)
}

///|
fn fail(path : Path, expected : String) -> Unit raise DecodeError {
  raise DecodeError(path~, expected~)
}

///|
/// The successful result of an operation, as the JSON text that the wrapper reads.
pub fn ok(value : Json) -> String {
  let envelope : Map[String, Json] = Map([])
  envelope["ok"] = value
  Json::object(envelope).stringify()
}

///|
/// The input error of an operation, as the JSON text that the wrapper reads and
/// throws as `DiagramsInputError`.
pub fn input_error(error : DecodeError) -> String {
  let DecodeError(path~, expected~) = error
  let detail : Map[String, Json] = Map([])
  detail["path"] = Json::string(path.render())
  detail["expected"] = Json::string(expected)
  let envelope : Map[String, Json] = Map([])
  envelope["error"] = Json::object(detail)
  Json::object(envelope).stringify()
}

///|
/// Parse the JSON text of a structured parameter. The wrapper writes this text with
/// `JSON.stringify`, so a parse error means that the caller gave a value that is not
/// plain data.
pub fn parse(text : String, path : Path) -> Json raise DecodeError {
  @json.parse(text) catch {
    _ => raise DecodeError(path~, expected="plain data")
  }
}

///|
/// The options object of an operation. An absent options parameter is `{}`.
pub fn options(
  text : String,
  path : Path,
  allowed : Array[String],
) -> Map[String, Json] raise DecodeError {
  object(parse(text, path), path, allowed)
}

///|
/// The properties of an object, after a check that it has no other property than
/// `allowed`.
pub fn object(
  value : Json,
  path : Path,
  allowed : Array[String],
) -> Map[String, Json] raise DecodeError {
  guard value is Object(properties) else {
    raise DecodeError(path~, expected="an object")
  }
  for name, _ in properties {
    if !allowed.contains(name) {
      fail(
        Field(path, name),
        if allowed.is_empty() {
          "no property"
        } else {
          "one of the properties " + quoted(allowed)
        },
      )
    }
  }
  properties
}

///|
/// The names in quotes, separated by commas.
fn quoted(names : Array[String]) -> String {
  names.map(name => "\"\{name}\"").join(", ")
}

///|
/// The value of an optional property. A missing property and `null` are absent.
pub fn optional(properties : Map[String, Json], name : String) -> Json? {
  match properties.get(name) {
    None | Some(Null) => None
    Some(value) => Some(value)
  }
}

///|
/// The value of a required property.
pub fn required(
  properties : Map[String, Json],
  name : String,
  path : Path,
) -> Json raise DecodeError {
  guard optional(properties, name) is Some(value) else {
    raise DecodeError(path=Field(path, name), expected="a value")
  }
  value
}

///|
/// The `kind` of an alternative and its properties. `kinds` names the alternatives of
/// the type, for the error message.
pub fn kind(
  value : Json,
  path : Path,
  kinds : Array[String],
) -> (String, Map[String, Json]) raise DecodeError {
  guard value is Object(properties) else {
    raise DecodeError(path~, expected="an object with a kind")
  }
  guard properties.get("kind") is Some(String(name)) && kinds.contains(name) else {
    raise DecodeError(
      path=Field(path, "kind"),
      expected="one of " + quoted(kinds),
    )
  }
  (name, properties)
}

///|
/// An alternative of an enum in which no alternative has data.
pub fn tag(
  value : Json,
  path : Path,
  kinds : Array[String],
) -> String raise DecodeError {
  guard value is String(name) && kinds.contains(name) else {
    raise DecodeError(path~, expected="one of " + quoted(kinds))
  }
  name
}

///|
pub fn decode_string(value : Json, path : Path) -> String raise DecodeError {
  guard value is String(text) else {
    raise DecodeError(path~, expected="a string")
  }
  text
}

///|
/// A `Char` is a string of one Unicode code point.
pub fn decode_char(value : Json, path : Path) -> Char raise DecodeError {
  guard value is String(text) else {
    raise DecodeError(path~, expected="a string of one character")
  }
  let chars = text.iter().collect()
  guard chars is [c] else {
    raise DecodeError(path~, expected="a string of one character")
  }
  c
}

///|
pub fn decode_bool(value : Json, path : Path) -> Bool raise DecodeError {
  match value {
    True => true
    False => false
    _ => raise DecodeError(path~, expected="a boolean")
  }
}

///|
/// An `Int` is a finite number without a fraction in the 32-bit signed range.
pub fn decode_int(value : Json, path : Path) -> Int32 raise DecodeError {
  guard value is Number(n, ..) &&
    n == n.floor() &&
    n >= -2147483648.0 &&
    n <= 2147483647.0 else {
    raise DecodeError(path~, expected="an integer in the 32-bit signed range")
  }
  n.to_int()
}

///|
/// A `Double` is a finite number.
pub fn decode_double(value : Json, path : Path) -> Double raise DecodeError {
  guard value is Number(n, ..) && !n.is_nan() && !n.is_inf() else {
    raise DecodeError(path~, expected="a finite number")
  }
  n
}

///|
/// The elements of an array, each decoded with `element`.
pub fn[T] decode_array(
  value : Json,
  path : Path,
  element : (Json, Path) -> T raise DecodeError,
) -> Array[T] raise DecodeError {
  guard value is Array(items) else {
    raise DecodeError(path~, expected="an array")
  }
  let decoded = []
  for i, item in items {
    decoded.push(element(item, Index(path, i)))
  }
  decoded
}

///|
/// The elements of a tuple of `arity` values.
pub fn tuple(
  value : Json,
  path : Path,
  arity : Int32,
) -> Array[Json] raise DecodeError {
  guard value is Array(items) && items.length() == arity else {
    raise DecodeError(path~, expected="an array of \{arity} values")
  }
  items
}

///|
/// The property of the object that stands for a number that is not finite in a JSON
/// value. JSON text has no form for NaN and the infinities, but a JavaScript number has,
/// so the transport marks them and the wrapper restores them (design DATA-1).
let non_finite_key : String = "$nonFinite"

///|
/// A JSON value is plain data. An object with only the property `$nonFinite` is a number
/// that is not finite.
pub fn decode_json(value : Json, path : Path) -> Json raise DecodeError {
  match value {
    Number(n, ..) if n.is_nan() || n.is_inf() =>
      raise DecodeError(path~, expected="a finite number")
    Array(items) =>
      Json::array(items.mapi((i, item) => decode_json(item, Index(path, i))))
    Object(properties) =>
      if properties.length() == 1 &&
        properties.get(non_finite_key) is Some(marker) {
        match marker {
          String("NaN") => Json::number(@double.not_a_number)
          String("Infinity") => Json::number(@double.infinity)
          String("-Infinity") => Json::number(@double.neg_infinity)
          _ =>
            raise DecodeError(
              path=Field(path, non_finite_key),
              expected="one of \"NaN\", \"Infinity\", \"-Infinity\"",
            )
        }
      } else {
        let decoded : Map[String, Json] = Map([])
        for name, item in properties {
          decoded[name] = decode_json(item, Field(path, name))
        }
        Json::object(decoded)
      }
    _ => value
  }
}

///|
pub fn encode_string(value : String) -> Json {
  Json::string(value)
}

///|
pub fn encode_char(value : Char) -> Json {
  Json::string(value.to_string())
}

///|
pub fn encode_bool(value : Bool) -> Json {
  Json::boolean(value)
}

///|
pub fn encode_int(value : Int32) -> Json {
  Json::number(value.to_double())
}

///|
pub fn encode_double(value : Double) -> Json {
  Json::number(value)
}

///|
/// A JSON value, with each number that is not finite marked as `{"$nonFinite": ...}`.
pub fn encode_json(value : Json) -> Json {
  match value {
    Number(n, ..) if n.is_nan() || n.is_inf() => {
      let marker : Map[String, Json] = Map([])
      marker[non_finite_key] = Json::string(
        if n.is_nan() {
          "NaN"
        } else if n > 0.0 {
          "Infinity"
        } else {
          "-Infinity"
        },
      )
      Json::object(marker)
    }
    Array(items) => Json::array(items.map(encode_json))
    Object(properties) => {
      let encoded : Map[String, Json] = Map([])
      for name, item in properties {
        encoded[name] = encode_json(item)
      }
      Json::object(encoded)
    }
    _ => value
  }
}

///|
pub fn[T] encode_array(items : Iter[T], element : (T) -> Json) -> Json {
  Json::array(items.map(element).collect())
}
