# Notices & attribution

LarpCode-termux is an independent community packaging project. It is **not
affiliated with, endorsed by, or sponsored by** LarpCode, OpenCode, Anomaly,
Cloudflare, Oven Breakfast (Bun) or any AI model provider.

## What this repo adapts from where

- **`tools/transplant/`** (transplant.py, revive_patch.py, probe_*.py,
  detect_layout.py, convert_layout.py, swap_tui.py, build-libopentui.sh;
  verify_artifact.py is a new addition) and **`patches/opentui/`** are adapted
  from [Hope2333/opencode-termux](https://github.com/Hope2333/opencode-termux)
  (MIT), which pioneered the "C1 revival" ELF surgery: grafting a bun-compiled
  module graph onto the official Android Bun base and patching
  `BUN_COMPILED.size`. Their engineering notes (docs on the transplant
  pipeline, the revive size-mode matrix, the bionic libopentui requirements)
  were essential and are referenced throughout `docs/`.
- **LarpCode** ([Tazmyan/LarpCode](https://github.com/Tazmyan/LarpCode), MIT)
  is the upstream application this repo packages. The binaries produced here
  are derived from the official `larpcode-linux-arm64` release assets,
  SHA-256-verified, and from the official
  [oven-sh/bun](https://github.com/oven-sh/bun) `bun-linux-aarch64-android`
  base (MIT).
- **opencode** ([anomalyco/opencode](https://github.com/anomalyco/opencode),
  MIT) is the application LarpCode itself is a fork of.
- Helper binaries installed by `helpers/` are the pinned upstream releases of
  [windtf/wireproxy](https://github.com/windtf/wireproxy),
  [ViRb3/wgcf](https://github.com/ViRb3/wgcf) and
  [Diniboy1123/usque](https://github.com/Diniboy1123/usque), verified against
  the SHA-256 values published by LarpCode's own dependency manifest
  (`packages/util/src/larpcode-egress-manifest.ts`).

## Trademarks

All product names, logos and brands mentioned are property of their
respective owners.

## Disclaimer

This project is provided "as is", without warranty of any kind. You use it at
your own risk; you are responsible for complying with the terms of service of
every service you connect to (including opencode.ai, Cloudflare WARP and any
AI provider). See LICENSE for the full MIT text.
