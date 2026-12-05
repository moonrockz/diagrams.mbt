///|
test "path identities do not use names" {
  assert_eq(@data_ids.value_id([]), "v")
  assert_eq(@data_ids.value_id([0, 2]), "v/0/2")
  assert_eq(@data_ids.member_id([0, 2]), "m/0/2")
}
