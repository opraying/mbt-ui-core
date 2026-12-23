///|
test "a prop bound to a signal gets the key and type it has when it is fixed" {
  let bound = fn(name : String, raw : String) {
    let key = "ui_prop:" + name
    (
      @UiHostCore.dyn_prop_key(key),
      @UiHostCore.decode_host_dyn_prop(key, raw).map(fn(p) { p.key() }),
    )
  }
  assert_eq(bound("width", "12"), (Some("width"), Some("width")))
  for
    entry in [
      ("elapse_ms", "4000.0"),
      ("animate_layout", "open"),
      ("cursor", "grab"),
      ("pan_swipe", "pages"),
      ("autofocus", "true"),
    ] {
    let key = Some("custom:" + entry.0)
    assert_eq(bound(entry.0, entry.1), (key, key))
  }
  guard @UiHostCore.decode_host_dyn_prop("ui_prop:elapse_ms", "4000.0")
    is Some(CustomProp(_, Num(ms))) else {
    fail("not a number")
  }
  assert_eq(ms, 4000.0)
  // What no host knows is no prop.
  assert_eq(bound("no_such_prop", "1"), (None, None))
}
