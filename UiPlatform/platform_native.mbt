///|
#borrow(buf)
extern "C" fn uiplatform_describe(buf : FixedArray[Byte]) -> Int32 = "uiplatform_describe"

///|
/// Native detection: the C target's predefined macros give the OS (so a
/// cross-compiled iOS/Android build reports its target, not the build
/// machine), plus the OS version and a best-effort idiom.
fn detect() -> PlatformInfo {
  let buf = FixedArray::make(256, b'\x00')
  let n = uiplatform_describe(buf)
  let sb = StringBuilder()
  for i in 0..<n {
    sb.write_char(buf[i].to_int().unsafe_to_char())
  }
  parse_record(sb.to_string(), fallback_os=Linux)
}
