# Network egress helpers on Termux

LarpCode can route its own HTTP(S) traffic through an app-scoped tunnel
(`larpcode egress mode direct|warp|tor`). On a phone this is often the part
you actually need, so this port ships the exact helper binaries LarpCode
pins — verified against the same SHA-256 values LarpCode itself uses.

## One-liner (wgcf + wireproxy + usque)

```bash
curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/helpers/install-warp-helpers.sh | sh
```

| Helper | Version | Role | Link |
|---|---|---|---|
| `wireproxy` | 1.1.3 | userspace WireGuard transport for the WARP tunnel | <https://github.com/windtf/wireproxy> |
| `wgcf` | 2.3.1 | registers a WARP account and generates the WireGuard profile | <https://github.com/ViRb3/wgcf> |
| `usque` | 5.0.0 | WARP **MASQUE** protocol registration/transport | <https://github.com/Diniboy1123/usque> |

All three publish official **static** linux/arm64 builds, so they run
natively on Termux (bionic) — no glibc, no root. They land in
`$PREFIX/opt/larpcode-helpers/` with symlinks in `$PREFIX/bin`, and
`install-warp-helpers.sh` checks the pinned SHA-256 of every download. Add
`--tor` to also install Tor:

```bash
curl -fsSL .../install-warp-helpers.sh | sh -s -- --tor
```

## Tor

Tor is packaged in Termux and needs no helper script:

```bash
pkg install tor
export LARPCODE_TOR_BIN="$PREFIX/bin/tor"
```

## curl-impersonate

Optional (browser TLS fingerprint for opencode.ai requests). There is no
bionic build; LarpCode degrades gracefully when it is missing. You can point
`LARPCODE_CURL_IMPERSONATE` at a copy running under Termux-glibc if you have
one — otherwise ignore the warning in `larpcode doctor`.

## Alternatives & companions

These are not required by LarpCode, but they solve the same "fresh Cloudflare
identity / tunnel from a phone" problem and all work on Termux:

| Tool | What it does | Termux install |
|---|---|---|
| [WarpGo](https://github.com/iknalos/WarpGo) | wgcf alternative: WARP account + WireGuard/MASQUE profile generator, also generates usque-style tokens | `go install github.com/iknalos/warpgo@latest` (`pkg install golang`) |
| [bash-warp-generator](https://github.com/ImMALWARE/bash-warp-generator) | one-liner bash script that emits a WARP WireGuard config (for wgcf-style tools) | run the repo's script in Termux |
| [WARP-UNLIMITED-ADVANCED](https://github.com/TheCaduceus/WARP-UNLIMITED-ADVANCED) | scripts/tools collection for re-registering WARP identities (uses wgcf under the hood) | clone & follow its README |
| [cloudflare-warp (shahradelahi)](https://github.com/shahradelahi/cloudflare-warp) | Go library/CLI around the WARP registration API | `go install ...` from the repo |
| [cloudflare-warp (vavrusa)](https://github.com/vavrusa/cloudflare-warp) | WARP client in C (OpenWrt-oriented), can run as a plain tunnel | build from source in Termux |
| [cloudflared](https://github.com/cloudflare/cloudflared) | Cloudflare Tunnel daemon (expose a local service to the internet) | `pkg install cloudflared` |
| [xray-core](https://github.com/XTLS/xray-core) | Xray proxy (VLESS/VMess/Trojan/...) — ships official **android-arm64** bionic builds | download `Xray-android-arm64-v8a.zip` from its releases, unzip to `$PREFIX/bin` |

Notes:

- Only **wgcf + wireproxy + usque** are wired into LarpCode's own WARP mode
  (`LARPCODE_WGCF_BIN`, `LARPCODE_WIREPROXY_BIN`, `LARPCODE_USQUE_BIN`); the
  rest are standalone tools you run next to it.
- Static Go binaries (wgcf/WarpGo/wireproxy) run on Termux directly; anything
  glibc-linked needs Termux glibc or `proot`.
- You are responsible for complying with the terms of Cloudflare WARP and
  every other service you connect these tools to.
