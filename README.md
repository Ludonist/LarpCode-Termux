[English](./README.md) | [Русский](./README.ru.md)

# LarpCode-termux

**LarpCode on Termux.** The community fork of OpenCode — with unlimited free
AI coding, Auto JB, app-scoped WARP/Tor egress and backups — running natively
on Android: **bionic runtime, zero glibc, no root.**

Built with the transplant method pioneered by
[Hope2333/opencode-termux](https://github.com/Hope2333/opencode-termux):
LarpCode's compiled JavaScript is grafted onto the official
[Android Bun](https://github.com/oven-sh/bun) base (v1.4.4 — the exact Bun
version LarpCode is compiled with).

## Quick install

```bash
curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/install.sh | sh
```

- If a **prebuilt binary** exists in [Releases](../../releases), it is
  downloaded, SHA-256-verified and installed — about a minute.
- Otherwise the installer **builds it on your device**: it fetches the
  upstream LarpCode asset + the official Android Bun base, runs the
  transplant pipeline (pure Python, no compiler needed) and — because it runs
  on a real device — executes `larpcode --version` as the final gate.

Requirements: Termux (F-Droid or GitHub build), Android 9+ (API 28+),
aarch64, ~600 MB free for the prebuilt path (~1.2 GB for the on-device
build), `pkg install python` for the build path.

## Status

| Part | State | Notes |
|---|---|---|
| Native bionic binary (v1.1.1) | **works (structurally verified 10/10; execve gate via install.sh on device)** | PIE aarch64, `/system/bin/linker64`, ~260 MB |
| One-liner install | works | prebuilt-first, on-device build fallback |
| WARP egress helpers | works | wgcf 2.3.1 + wireproxy 1.1.3 + usque 5.0.0, official static arm64 builds |
| Tor egress | works | `pkg install tor` + `LARPCODE_TOR_BIN` |
| Interactive TUI | **experimental** | needs the bionic `libopentui.so` swap — on-device build recipe in [docs/tui.md](./docs/tui.md); headless (`serve`, `run`, `doctor`) is reliable |
| x86_64 phones | not yet | android Bun ships x64 builds too; the pipeline is aarch64-first |

## WARP / Tor egress on a phone

LarpCode can route its own requests through an app-scoped tunnel. Install
the exact helper versions LarpCode pins (SHA-256-verified):

```bash
curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/helpers/install-warp-helpers.sh | sh
```

Then in LarpCode: `larpcode egress mode warp` (or Settings → Network).
`helpers/README.md` also covers Tor, xray-core (official android-arm64
builds), cloudflared (`pkg install cloudflared`) and alternatives (WarpGo,
bash-warp-generator, WARP-UNLIMITED-ADVANCED, …).

## How it works

LarpCode publishes glibc binaries; Termux is bionic. But LarpCode is a
Bun-compiled standalone ELF — its whole app lives in a `.bun` section, and
Bun officially ships bionic Android builds. So the pipeline extracts the
`.bun` module graph from the upstream release asset (SHA-256-verified
against `config/larpcode.json`), grafts it onto the official
`bun-linux-aarch64-android` 1.4.4 base (`revive_patch.py`, plain-offset
size-mode), and extends the writable `PT_LOAD` — resulting in one native
executable that Android's own linker runs directly.

Details: [docs/how-it-works.md](./docs/how-it-works.md) ·
build guide: [docs/build.md](./docs/build.md) ·
TUI: [docs/tui.md](./docs/tui.md)

## Verification & honesty

- **CI is evidence-only** (an x86 runner cannot exec an aarch64 bionic PIE):
  it produces the binary plus `report.json`/`verify.json`. The structural
  gate proves the product equals the stock Android Bun **except 11 patched
  bytes** plus the hash-identical LarpCode graph.
- **The execve gate runs where it can**: on-device builds must answer
  `larpcode --version` with the right version; prebuilt installs get the same
  smoke test.
- Sandbox run for 1.1.1: 10/10 structural checks PASS —
  [evidence/sandbox-1.1.1/](./evidence/sandbox-1.1.1/).
- Full boundary table: [docs/verification.md](./docs/verification.md).

## Supported versions

| LarpCode | Source asset verified | Pipeline run |
|---|---|---|
| 1.1.1 | sha256 ✓ (registry + upstream SHA256SUMS) | sandbox run, 10/10 structural PASS; registry entry marked `verified` |
| 1.1.0 | sha256 ✓ | same section-era format; run via `make transplant VER=1.1.0` |
| 1.0.2 | sha256 ✓ | first release with a linux-arm64 asset; same pipeline |

(v1.0.0 / v1.0.1 were Windows-only upstream.) New upstream releases are
picked up weekly by the `check-upstream` workflow, which files a build
request issue.

## Building & releases

```bash
make transplant VER=1.1.1     # fetch -> graft -> structural verify
make dist VER=1.1.1           # stage release assets + SHA256SUMS
```

GitHub Actions (*Build Native Android (transplant)*, `workflow_dispatch`)
runs the same pipeline on demand and publishes
`larpcode-android-<ver>-aarch64` + `.sha256` + `report`/`verify` JSONs to a
release tagged `android-v<ver>` — that asset is what `install.sh` downloads.

## Credits & legal

- Transplant pipeline, `revive` surgery, bionic OpenTUI build recipe and
  patches: **[Hope2333/opencode-termux](https://github.com/Hope2333/opencode-termux)** (MIT) — adapted, with gratitude.
- Upstream application: **[Tazmyan/LarpCode](https://github.com/Tazmyan/LarpCode)** (MIT), a community fork of
  [anomalyco/opencode](https://github.com/anomalyco/opencode).
- Runtime base: **[oven-sh/bun](https://github.com/oven-sh/bun)** official Android builds (MIT).

Independent community packaging — **not affiliated with** LarpCode, OpenCode,
Anomaly, Cloudflare or any AI provider. Provided "as is" under the
[MIT License](./LICENSE); you are responsible for complying with the terms of
every service you connect to. See [NOTICE.md](./NOTICE.md).
