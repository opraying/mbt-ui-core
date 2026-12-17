///|
test "Os / Idiom names round-trip" {
  for o in [@UiPlatform.Os::Ios, Android, Macos, Windows, Linux, Web] {
    assert_eq(@UiPlatform.Os::from_name(o.name()), Some(o))
  }
  for i in [@UiPlatform.Idiom::Phone, Pad, Mac, Tv, Watch, Vision, Desktop] {
    assert_eq(@UiPlatform.Idiom::from_name(i.name()), Some(i))
  }
  assert_eq(@UiPlatform.Os::from_name("darwin"), Some(Macos))
  assert_eq(@UiPlatform.Os::from_name("beos"), None)
}

///|
test "detected platform is self-consistent" {
  @UiPlatform.reset_info()
  let info = @UiPlatform.current()
  assert_false(info.name.is_empty())
  assert_false(info.version.is_empty())
  assert_eq(@UiPlatform.is_desktop(), info.idiom == Desktop)
  assert_eq(@UiPlatform.is_mobile(), !@UiPlatform.is_desktop())
  assert_eq(@UiPlatform.is_native(), info.os != Web)
  // Detection is cached: the same value every call.
  assert_eq(@UiPlatform.current(), info)
}

///|
test "set_info / with_info override and restore" {
  @UiPlatform.reset_info()
  let detected = @UiPlatform.current()
  let pad = @UiPlatform.PlatformInfo::new(Ios, version="18.2", idiom=Pad)
  let seen = @UiPlatform.with_info(pad, fn() {
    (@UiPlatform.os(), @UiPlatform.idiom(), @UiPlatform.is_mobile())
  })
  assert_eq(seen, (Ios, Pad, true))
  assert_eq(@UiPlatform.current(), detected)
  @UiPlatform.set_info(@UiPlatform.PlatformInfo::new(Android, version="35"))
  assert_true(@UiPlatform.is_android())
  assert_eq(@UiPlatform.idiom(), Phone)
  assert_eq(@UiPlatform.current().major_version(), 35)
  @UiPlatform.reset_info()
  assert_eq(@UiPlatform.current(), detected)
}

///|
test "select lookup order: os, desktop/mobile, native, default" {
  let run = fn(info : @UiPlatform.PlatformInfo, f : () -> String) -> String {
    @UiPlatform.with_info(info, f)
  }
  let mac = @UiPlatform.PlatformInfo::new(Macos, version="15.2")
  let iphone = @UiPlatform.PlatformInfo::new(Ios, version="18.2")
  let web_phone = @UiPlatform.PlatformInfo::new(Web, idiom=Phone)
  let web_desk = @UiPlatform.PlatformInfo::new(Web)
  let catalyst = @UiPlatform.PlatformInfo::new(Ios, idiom=Mac, catalyst=true)
  assert_eq(
    run(mac, fn() {
      @UiPlatform.select(macos="m", desktop="d", native="n", default="-")
    }),
    "m",
  )
  assert_eq(
    run(mac, fn() { @UiPlatform.select(desktop="d", native="n", default="-") }),
    "d",
  )
  assert_eq(
    run(iphone, fn() {
      @UiPlatform.select(desktop="d", native="n", default="-")
    }),
    "n",
  )
  assert_eq(
    run(iphone, fn() {
      @UiPlatform.select(mobile="mo", native="n", default="-")
    }),
    "mo",
  )
  // The web is never `native`; a phone browser is mobile.
  assert_eq(
    run(web_phone, fn() { @UiPlatform.select(native="n", default="-") }),
    "-",
  )
  assert_eq(
    run(web_phone, fn() { @UiPlatform.select(mobile="mo", default="-") }),
    "mo",
  )
  assert_eq(
    run(web_desk, fn() { @UiPlatform.select(desktop="d", default="-") }),
    "d",
  )
  // Catalyst runs the iOS backend: mobile, ios key applies.
  assert_eq(
    run(catalyst, fn() { @UiPlatform.select(ios="i", desktop="d", default="-") }),
    "i",
  )
  assert_eq(
    run(catalyst, fn() { @UiPlatform.select(desktop="d", default="-") }),
    "-",
  )
}

///|
test "major_version parses the leading integer" {
  assert_eq(
    @UiPlatform.PlatformInfo::new(Macos, version="15.2").major_version(),
    15,
  )
  assert_eq(
    @UiPlatform.PlatformInfo::new(Android, version="35").major_version(),
    35,
  )
  assert_eq(@UiPlatform.PlatformInfo::new(Web).major_version(), 0)
}
