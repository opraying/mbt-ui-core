///|
test "native platform prop wires split by platform prefix" {
  assert_eq(@UiHostCore.native_platform_prop_wires_for("macos"), [
    "macosKeyEquivalent", "macosKeyModifiers",
  ])
  assert_eq(@UiHostCore.native_platform_prop_wires_for("ios"), [
    "iosTextContentType", "iosKeyboardType",
  ])
  assert_eq(@UiHostCore.native_platform_prop_wires_for("android"), [
    "androidAutofillHints", "androidImeAction",
  ])
  assert_eq(@UiHostCore.native_platform_prop_wires_for("windows"), [
    "windowsAccessKey",
  ])
  assert_eq(@UiHostCore.native_platform_prop_wires_for("linux"), [])
}
