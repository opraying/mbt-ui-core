///|
/// The operating system family the app runs on (`platform.os`).
///
/// iPadOS, tvOS, watchOS, visionOS and Mac Catalyst report `Ios` and are told
/// apart by `Idiom` / `PlatformInfo::catalyst`.
#derive(Eq, Debug)
pub(all) enum Os {
  Ios
  Android
  Macos
  Windows
  Linux
  Web
}

///|
/// The wire / TS name: `"ios"`, `"android"`, `"macos"`, `"windows"`,
/// `"linux"` or `"web"`.
pub fn Os::name(self : Os) -> String {
  match self {
    Ios => "ios"
    Android => "android"
    Macos => "macos"
    Windows => "windows"
    Linux => "linux"
    Web => "web"
  }
}

///|
/// Parse an `Os::name` (also accepts `"darwin"`, `"win32"`, `"browser"`).
pub fn Os::from_name(name : String) -> Os? {
  match name {
    "ios" | "ipados" | "tvos" | "watchos" | "visionos" => Some(Ios)
    "android" => Some(Android)
    "macos" | "darwin" | "osx" => Some(Macos)
    "windows" | "win32" => Some(Windows)
    "linux" => Some(Linux)
    "web" | "browser" => Some(Web)
    _ => None
  }
}

///|
/// The interface idiom (`platform.idiom`).
#derive(Eq, Debug)
pub(all) enum Idiom {
  Phone
  Pad
  /// Mac Catalyst's "Optimize for Mac" UIKit idiom (a mobile idiom).
  Mac
  Tv
  Watch
  Vision
  Desktop
}

///|
pub fn Idiom::name(self : Idiom) -> String {
  match self {
    Phone => "phone"
    Pad => "pad"
    Mac => "mac"
    Tv => "tv"
    Watch => "watch"
    Vision => "vision"
    Desktop => "desktop"
  }
}

///|
pub fn Idiom::from_name(name : String) -> Idiom? {
  match name {
    "phone" => Some(Phone)
    "pad" | "tablet" => Some(Pad)
    "mac" => Some(Mac)
    "tv" => Some(Tv)
    "watch" => Some(Watch)
    "vision" => Some(Vision)
    "desktop" => Some(Desktop)
    _ => None
  }
}

///|
/// What the app runs on. It does not change while the app runs (a host may
/// refine it once at start-up with `set_info`).
#derive(Eq, Debug)
pub(all) struct PlatformInfo {
  os : Os
  /// OS version: `"major.minor"` on Apple, Windows and Linux (kernel);
  /// the API level on Android; `"0.0"` on the web or when unknown.
  version : String
  idiom : Idiom
  /// iOS code running under Mac Catalyst (any idiom).
  catalyst : Bool
  /// The platform's own name: `os.name()` for the built-in platforms, or an
  /// embedder's name (e.g. `"miniprogram"`) whose device OS is `os`.
  name : String
}

///|
/// The desktop/mobile rule (one rule for `desktop={…}` props, `select`'s
/// `desktop`/`mobile` keys and adaptive components): macOS, Windows, Linux
/// and desktop-idiom browsers are desktop; iOS (incl. Catalyst), Android and
/// phone/tablet browsers are mobile.
pub fn PlatformInfo::is_desktop(self : PlatformInfo) -> Bool {
  self.idiom == Desktop
}

///|
/// The major version as an integer (`0` when unknown).
pub fn PlatformInfo::major_version(self : PlatformInfo) -> Int32 {
  let mut n = 0
  for ch in self.version {
    let c = ch.to_int()
    if c < 48 || c > 57 {
      break
    }
    n = n * 10 + (c - 48)
  }
  n
}

///|
/// The default idiom of an OS when the host has not refined it.
pub fn default_idiom(os : Os) -> Idiom {
  match os {
    Ios | Android => Phone
    Macos | Windows | Linux | Web => Desktop
  }
}

///|
/// Build a `PlatformInfo` with defaults for everything but `os`.
pub fn PlatformInfo::new(
  os : Os,
  version~ : String = "0.0",
  idiom? : Idiom,
  catalyst~ : Bool = false,
  name? : String,
) -> PlatformInfo {
  {
    os,
    version,
    idiom: match idiom {
      Some(i) => i
      None => default_idiom(os)
    },
    catalyst,
    name: match name {
      Some(n) => n
      None => os.name()
    },
  }
}

///|
let platform_override : Ref[PlatformInfo?] = Ref(None)

///|
let platform_detected : Ref[PlatformInfo?] = Ref(None)

///|
/// The platform the app runs on: a host's `set_info`, else detection
/// (computed once).
pub fn current() -> PlatformInfo {
  match platform_override.val {
    Some(info) => info
    None =>
      match platform_detected.val {
        Some(info) => info
        None => {
          let info = detect()
          platform_detected.val = Some(info)
          info
        }
      }
  }
}

///|
/// Replace the detected platform: hosts call it once at start-up with what
/// only they know (UIKit's idiom, an embedder's `name`); tests use it to run
/// as another platform.
pub fn set_info(info : PlatformInfo) -> Unit {
  platform_override.val = Some(info)
}

///|
/// Drop a `set_info` override and go back to detection.
pub fn reset_info() -> Unit {
  platform_override.val = None
}

///|
/// Run `f` as `info` (tests), restoring the previous override afterwards.
pub fn[T] with_info(info : PlatformInfo, f : () -> T) -> T {
  let prev = platform_override.val
  platform_override.val = Some(info)
  let out = f()
  platform_override.val = prev
  out
}

///|
pub fn os() -> Os {
  current().os
}

///|
pub fn version() -> String {
  current().version
}

///|
pub fn idiom() -> Idiom {
  current().idiom
}

///|
pub fn is_desktop() -> Bool {
  current().is_desktop()
}

///|
pub fn is_mobile() -> Bool {
  !current().is_desktop()
}

///|
pub fn is_catalyst() -> Bool {
  current().catalyst
}

///|
/// Every platform except the web.
pub fn is_native() -> Bool {
  current().os != Web
}

///|
pub fn is_ios() -> Bool {
  current().os == Ios
}

///|
pub fn is_android() -> Bool {
  current().os == Android
}

///|
pub fn is_macos() -> Bool {
  current().os == Macos
}

///|
pub fn is_windows() -> Bool {
  current().os == Windows
}

///|
pub fn is_linux() -> Bool {
  current().os == Linux
}

///|
pub fn is_web() -> Bool {
  current().os == Web
}

///|
/// The value for the current platform. Lookup order: the OS's own key, then
/// `desktop` / `mobile` (the desktop rule), then `native` (all but the web),
/// then `default`.
///
/// Prefer `if @UiPlatform.is_macos() { … }` for code paths that should be
/// dropped from other platforms' builds; `select` is for values.
pub fn[T] select(
  ios? : T,
  android? : T,
  macos? : T,
  windows? : T,
  linux? : T,
  web? : T,
  desktop? : T,
  mobile? : T,
  native? : T,
  default~ : T,
) -> T {
  let info = current()
  let own = match info.os {
    Ios => ios
    Android => android
    Macos => macos
    Windows => windows
    Linux => linux
    Web => web
  }
  match own {
    Some(v) => return v
    None => ()
  }
  let kind = if info.is_desktop() { desktop } else { mobile }
  match kind {
    Some(v) => return v
    None => ()
  }
  if info.os != Web {
    match native {
      Some(v) => return v
      None => ()
    }
  }
  default
}

///|
/// Parse the `os|version|idiom|catalyst|name` record the detectors produce.
/// Missing or unknown fields fall back to defaults; an unknown OS gives
/// `fallback_os`.
fn parse_record(raw : String, fallback_os~ : Os) -> PlatformInfo {
  let parts : Array[String] = []
  for p in raw.split("|") {
    parts.push(p.to_owned())
  }
  let field = fn(i : Int32) -> String {
    if i < parts.length() {
      parts[i]
    } else {
      ""
    }
  }
  let os = match Os::from_name(field(0)) {
    Some(o) => o
    None => fallback_os
  }
  let version = if field(1).is_empty() { "0.0" } else { field(1) }
  let idiom = match Idiom::from_name(field(2)) {
    Some(i) => i
    None => default_idiom(os)
  }
  let catalyst = field(3) == "1" || field(3) == "true"
  let name = if field(4).is_empty() { os.name() } else { field(4) }
  { os, version, idiom, catalyst, name, }
}
