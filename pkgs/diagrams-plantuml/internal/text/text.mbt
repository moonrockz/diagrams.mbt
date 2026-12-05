///|
/// The owned text of the half-open UTF-16 range `start` to `end` of `text`.
pub fn slice(text : String, start : Int32, end : Int32) -> String {
  text.exact_view(start~, end~).to_owned()
}

///|
fn is_space_unit(c : Int32) -> Bool {
  c == 32 || c == 9 || c == 0xfeff
}

///|
/// `text` without leading and trailing spaces, tabs and byte-order marks.
pub fn trim(text : String) -> String {
  let mut a = 0
  let mut b = text.length()
  while a < b && is_space_unit(text.code_unit_at(a).to_int()) {
    a += 1
  }
  while b > a && is_space_unit(text.code_unit_at(b - 1).to_int()) {
    b -= 1
  }
  slice(text, a, b)
}

///|
/// True when `text` calls a preprocessor function such as `%date()`.
pub fn has_preprocessor_call(text : String) -> Bool {
  let n = text.length()
  let mut i = 0
  while i < n {
    if text.code_unit_at(i).to_int() == 37 {
      let mut j = i + 1
      fn name(c : Int32) -> Bool {
        (c >= 97 && c <= 122) ||
        (c >= 65 && c <= 90) ||
        c == 95 ||
        (c >= 48 && c <= 57)
      }
      while j < n && name(text.code_unit_at(j).to_int()) {
        j += 1
      }
      if j > i + 1 && j < n && text.code_unit_at(j).to_int() == 40 {
        let first = text.code_unit_at(i + 1).to_int()
        if !(first >= 48 && first <= 57) {
          return true
        }
      }
      i = j
    } else {
      i += 1
    }
  }
  false
}
