///|
extern "js" fn uiplatform_js_describe() -> String =
  #|() => {
  #|  const g = globalThis;
  #|  const inj = g.__VERX_PLATFORM__;
  #|  if (inj && typeof inj === "object" && typeof inj.os === "string") {
  #|    return [inj.os, inj.version ?? "", inj.idiom ?? "", inj.catalyst ? "1" : "0", inj.name ?? ""].join("|");
  #|  }
  #|  const apple = (os) => {
  #|    switch (os) {
  #|      case "watchos": return "ios||watch|0|watchos";
  #|      case "tvos": return "ios||tv|0|tvos";
  #|      case "visionos": return "ios||vision|0|visionos";
  #|      default: return os + "||||";
  #|    }
  #|  };
  #|  const baked = typeof __HOLT_OS__ === "string" ? __HOLT_OS__ : undefined;
  #|  if (baked && baked !== "other") return apple(baked);
  #|  if (typeof g.__holtOs === "string" && g.__holtOs.length > 0) return apple(g.__holtOs);
  #|  if (typeof g.document === "object" && typeof g.navigator === "object") {
  #|    const mm = (q) => { try { return !!(g.matchMedia && g.matchMedia(q).matches); } catch (_) { return false; } };
  #|    const w = Math.min(g.screen?.width ?? g.innerWidth ?? 0, g.screen?.height ?? g.innerHeight ?? 0);
  #|    const desktop = mm("(pointer: fine)") && (g.innerWidth ?? 0) >= 600;
  #|    const idiom = desktop ? "desktop" : (w >= 600 ? "pad" : "phone");
  #|    return ["web", "0.0", idiom, "0", "web"].join("|");
  #|  }
  #|  return ["web", "0.0", "desktop", "0", "web"].join("|");
  #|}

///|
/// JS detection, first match wins:
/// 1. `globalThis.__VERX_PLATFORM__ = { os, version, idiom, catalyst, name }`
///    injected by an embedding host before the bundle runs;
/// 2. the guest compiler's `__HOLT_OS__` bundle define (`"other"` = a bundle
///    shared by several OSes, skipped);
/// 3. the host's runtime `globalThis.__holtOs`;
/// 4. a browser: `web`, desktop idiom with a fine pointer and >= 600pt;
/// 5. otherwise `web` / desktop (Node, SSR).
fn detect() -> PlatformInfo {
  parse_record(uiplatform_js_describe(), fallback_os=Web)
}
