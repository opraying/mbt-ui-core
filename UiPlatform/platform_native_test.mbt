///|
test "native detection reports a real OS version" {
  @UiPlatform.reset_info()
  let info = @UiPlatform.current()
  assert_true(info.os != Web)
  assert_true(info.major_version() > 0)
}
