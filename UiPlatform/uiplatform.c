// Native platform identity for opraying/ui-core/UiPlatform.
// Writes "os|version|idiom|catalyst|name" (ASCII) into buf; returns its length.
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

#if defined(__APPLE__)
#include <TargetConditionals.h>
#include <sys/sysctl.h>
#include <sys/types.h>
#elif defined(__ANDROID__)
#include <sys/system_properties.h>
#elif defined(_WIN32)
#include <windows.h>
#else
#include <sys/utsname.h>
#endif

#if defined(__APPLE__) || !(defined(__ANDROID__) || defined(_WIN32))
static void uiplatform_major_minor(const char *src, char *dst, size_t cap) {
  // Keep "major.minor" of a dotted version ("14.5.1" -> "14.5", "6.12.3-x" -> "6.12").
  size_t i = 0, dots = 0;
  while (src[i] && i + 1 < cap) {
    char c = src[i];
    if (c == '.') {
      if (++dots == 2) break;
    } else if (c < '0' || c > '9') {
      break;
    }
    dst[i] = c;
    i++;
  }
  dst[i] = 0;
  if (i == 0) snprintf(dst, cap, "0.0");
}
#endif

static void uiplatform_version(char *out, size_t cap) {
  snprintf(out, cap, "0.0");
#if defined(__APPLE__)
  char raw[64] = {0};
  size_t len = sizeof(raw) - 1;
  if (sysctlbyname("kern.osproductversion", raw, &len, NULL, 0) == 0) {
    uiplatform_major_minor(raw, out, cap);
  }
#elif defined(__ANDROID__)
  char sdk[PROP_VALUE_MAX] = {0};
  if (__system_property_get("ro.build.version.sdk", sdk) > 0) {
    snprintf(out, cap, "%s", sdk);
  }
#elif defined(_WIN32)
  typedef LONG(WINAPI * RtlGetVersionFn)(OSVERSIONINFOW *);
  HMODULE ntdll = GetModuleHandleW(L"ntdll.dll");
  if (ntdll) {
    RtlGetVersionFn fn = (RtlGetVersionFn)GetProcAddress(ntdll, "RtlGetVersion");
    OSVERSIONINFOW vi;
    memset(&vi, 0, sizeof(vi));
    vi.dwOSVersionInfoSize = sizeof(vi);
    if (fn && fn(&vi) == 0) {
      snprintf(out, cap, "%lu.%lu", (unsigned long)vi.dwMajorVersion, (unsigned long)vi.dwMinorVersion);
    }
  }
#else
  struct utsname u;
  if (uname(&u) == 0) uiplatform_major_minor(u.release, out, cap);
#endif
}

#if defined(__APPLE__) && TARGET_OS_IPHONE && !TARGET_OS_MACCATALYST
// iPhone vs iPad from the model identifier (the simulator exposes the
// simulated model in SIMULATOR_MODEL_IDENTIFIER).
__attribute__((unused)) static const char *uiplatform_ios_idiom(void) {
  const char *sim = getenv("SIMULATOR_MODEL_IDENTIFIER");
  char model[64] = {0};
  if (sim && *sim) {
    snprintf(model, sizeof(model), "%s", sim);
  } else {
    size_t len = sizeof(model) - 1;
    if (sysctlbyname("hw.machine", model, &len, NULL, 0) != 0) model[0] = 0;
  }
  if (strncmp(model, "iPad", 4) == 0) return "pad";
  return "phone";
}
#endif

int32_t uiplatform_describe(uint8_t *buf) {
  const char *os = "linux";
  const char *idiom = "desktop";
  int catalyst = 0;
#if defined(__APPLE__)
#if TARGET_OS_MACCATALYST
  os = "ios";
  idiom = "pad";
  catalyst = 1;
#elif defined(TARGET_OS_VISION) && TARGET_OS_VISION
  os = "ios";
  idiom = "vision";
#elif TARGET_OS_WATCH
  os = "ios";
  idiom = "watch";
#elif TARGET_OS_TV
  os = "ios";
  idiom = "tv";
#elif TARGET_OS_IPHONE
  os = "ios";
  idiom = uiplatform_ios_idiom();
#else
  os = "macos";
  idiom = "desktop";
#endif
#elif defined(__ANDROID__)
  os = "android";
  idiom = "phone";
#elif defined(_WIN32)
  os = "windows";
  idiom = "desktop";
#endif
  char version[32];
  uiplatform_version(version, sizeof(version));
  int n = snprintf((char *)buf, 255, "%s|%s|%s|%d|%s", os, version, idiom, catalyst, os);
  if (n < 0) return 0;
  return n > 255 ? 255 : n;
}
