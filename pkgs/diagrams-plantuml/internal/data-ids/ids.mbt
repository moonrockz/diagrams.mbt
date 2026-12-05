///|
/// The identity of the value at an ownership path. The root value is `v`;
/// the value of member 2 of the value of root member 0 is `v/0/2`.
pub fn value_id(path : ArrayView[Int32]) -> String {
  path_id("v", path)
}

///|
/// The identity of the member occurrence at an ownership path, for example
/// `m/0/2`. Member identities never use names or scalar text.
pub fn member_id(path : ArrayView[Int32]) -> String {
  path_id("m", path)
}

///|
fn path_id(head : String, path : ArrayView[Int32]) -> String {
  let out = StringBuilder()
  out.write_string(head)
  for position in path {
    out.write_char('/')
    out.write_string(position.to_string())
  }
  out.to_string()
}
