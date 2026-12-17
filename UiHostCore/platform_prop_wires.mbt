///|
/// Wire keys of the per-platform props (`<os><Prop>`, e.g.
/// `macosKeyEquivalent`) the native backends apply. The guest sends one only
/// on its platform; the matching backend dispatches on it (HostAppKit
/// `macos*`, HostUIKit `ios*`, HostAndroid `android*`, HostWinUI3 `windows*`). Each backend's whitebox test pins its subset,
/// and a consumer's wire contract checks the ui-kit platform prop table
/// against this list, so a spec prop without a host implementation fails a
/// test instead of being silently ignored on device.
pub let native_platform_prop_wires : Array[String] = [
  "macosKeyEquivalent", "macosKeyModifiers", "iosTextContentType", "iosKeyboardType",
  "androidAutofillHints", "androidImeAction", "windowsAccessKey",
]

///|
/// The subset of `native_platform_prop_wires` for one platform prefix
/// (`"macos"`, `"ios"`, ...).
pub fn native_platform_prop_wires_for(platform : String) -> Array[String] {
  native_platform_prop_wires.filter(fn(w) {
    w.has_prefix(platform) &&
    w.length() > platform.length() &&
    w[platform.length()] >= 'A' &&
    w[platform.length()] <= 'Z'
  })
}
