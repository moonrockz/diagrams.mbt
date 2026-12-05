///|
test "every pinned annotator renders through public Mermaid convenience" {
  assert_eq(@icon_ref.registry_keys().length(), 523)
  for key in @icon_ref.registry_keys() {
    let result = @mermaid.render_svg("zenuml\n@" + key + " A\nA->B: notify\n")
    assert_false(
      result.diagnostics.iter().any(d => d.severity == Error),
      msg=key,
    )
    assert_false(
      result.diagnostics.iter().any(d => d.code.contains("unknown-icon")),
      msg=key,
    )
    assert_true(result.output.unwrap().contains("zenuml:" + key), msg=key)
    assert_true(result.output.unwrap().contains("<symbol"), msg=key)
  }
}

///|
test "one symbol output stays bounded independently of full registry size" {
  let result = @mermaid.render_svg("zenuml\n@Actor A\nA->B: notify\n").output.unwrap()
  assert_eq(result.split("<symbol ").count() - 1, 1)
  assert_true(result.length() < 50000)
  assert_false(result.contains("Arch_AWS-Lambda"))
  assert_true(result.contains("MIT License"))
}
