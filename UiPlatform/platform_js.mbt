///|
extern "js" fn uiplatform_js_describe() -> String =
  #|() => {
  #|  const g = globalThis;
  #|  const inj = g.__VERX_PLATFORM__;
  #|  if (inj && typeof inj === "object" && typeof inj.os === "string") {
  #|    return [inj.os, inj.version ?? "", inj.idiom ?? "", inj.catalyst ? "1" : "0", inj.name ?? ""].join("|");
  #|  }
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
/// JS detection: an embedding host (Hermes in a native shell) injects
/// `globalThis.__VERX_PLATFORM__ = { os, version, idiom, catalyst, name }`
/// before the bundle runs; otherwise a browser is `web` with a desktop idiom
/// when it has a fine pointer and is at least 600pt wide.
fn detect() -> PlatformInfo {
  parse_record(uiplatform_js_describe(), fallback_os=Web)
}
