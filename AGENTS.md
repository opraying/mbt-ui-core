# ui-core (`mbt-ui-core`)

Module `opraying/ui-core` (`supported_targets = "native+js"`): pure, zero-FFI UI protocol layer (`UiHostCore`, `ViewSessionContext`, `UiCanvas`, `UiCanvas2D`, `UiGpu`, `UiGpuView`, `UiVideo`, `UiWebView`, `HostClock`, `UiGuest`) shared across hosts, kits, guests, and third-party plugins.

## Layout

| Path          | Role                                                                                             |
| ------------- | ------------------------------------------------------------------------------------------------ |
| `UiHostCore/` | Wire protocol types (`NativeKind`, `HostProp`, `HostEvent`, `ViewSessionContext`, `AnimValue`)   |
| `UiCanvas/`   | HDB1 2D canvas draw-batch binary codec and canvas protocol constants                             |
| `UiCanvas2D/` | `CanvasRenderingContext2D` facade lowering into HDB1 batches                                     |
| `UiGpu/`      | `ui:custom:gpu` protocol and backend-selection descriptors                                       |
| `UiGpuView/`  | `ui:custom:gpu` custom-view controller installing onto any `ViewSessionContext[Int32]`          |
| `UiVideo/`    | `ui:custom:video` protocol constants & helpers                                                   |
| `UiWebView/`  | `ui:custom:webview` protocol constants & helpers                                                 |
| `HostClock/`  | Deterministic pure-MoonBit `HostClock`, timers, and FIFO completion queue                        |
| `UiGuest/`    | Engine-neutral `GuestUi` & `ComponentHost` traits, `GuestEvent`, and pure lowering helpers       |
| `scripts/`    | `ci.sh` check and test runner for `native` and `js`                                              |

## Invariants

- **Zero FFI & zero layout/style/motion engines**: `moon.mod` may ONLY import pure value/reactive modules (`colors`, `reactive`, `host-value`). Never import `objc2`, `jni`, `win32`, `linux`, `hermes`, `webgpu`, `webaudio`, `taffy`, `tailwind`, `fabric`, `motion`, `ui-host`, or `ui-native`.
- **Both `native` and `js` targets**: Every package has `supported_targets = "native+js"` and must pass `moon check --deny-warn` and `moon test` on both `native` and `js`.
- **Single-process checking & loop bans**: Run `moon check --deny-warn --target native` / `--target js` as whole-module commands; never loop per-package `moon check` or delete caches as a first move.
- **No machine-local paths or credentials**: Never hardcode `/Users/...` or host credentials.

## Forced Recipes

| #  | Situation                | Command (from repo root)                              | Forbidden substitutes     |
| -- | ------------------------ | ----------------------------------------------------- | ------------------------- |
| R3 | Whole-module check       | `moon check --deny-warn --target native` and `--target js` | per-package loop          |
| R4 | Unit tests               | `moon test --target native` and `--target js`         | skipping `js` target      |
| R6 | Full CI gate             | `./scripts/ci.sh`                                     | running `ci.sh` per save  |

## Guardrails

- Keep `UiHostCore` free of engine internals (`Taffy`, `FabricStyle`, `Tailwind`, `MotionCore`).
- Preserve backwards-compatible wire codecs (`HDB1`, `HostProp`, `HostEvent`) shared with `opraying/ui-host`.

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"`. Never leave in-repo `_build/` or `.mooncakes/`.
- **Temp files (`scratchpad/`)**: Put all temporary scripts/logs in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`.
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.

## Development & Release Workflow

- **Daily loop**: Edit -> `moon fmt` -> `moon info` -> `moon check --deny-warn --target native && moon check --deny-warn --target js` -> `moon test` (`native` + `js`) -> commit with Conventional Commits.
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually.
