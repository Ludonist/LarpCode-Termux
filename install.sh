#!/usr/bin/env sh
# install.sh — LarpCode for Termux, one-liner bootstrap.
#
#   curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/install.sh | sh
#
# What it does:
#   1. Prefers a prebuilt binary from this repo's GitHub Releases
#      (larpcode-android-<ver>-aarch64, sha256-verified) and installs it.
#   2. If no prebuilt binary exists yet, builds it ON DEVICE: downloads the
#      upstream LarpCode release asset + the official android Bun base and
#      grafts them with the transplant pipeline (python3 stdlib only). On a
#      real Termux device this also runs the strongest check: executing
#      `larpcode --version` and matching the version string.
#
# Override the version:   sh install.sh 1.1.0        (or LARPCODE_TERMUX_VERSION=1.1.0)
# Force an on-device build: LARPCODE_TERMUX_FORCE_BUILD=1 sh install.sh
set -u

REPO="Ludonist/LarpCode-termux"
RAW="https://raw.githubusercontent.com/$REPO/main"
GITHUB_RELEASES="https://github.com/$REPO/releases"
DEFAULT_VERSION="1.1.1"

say()  { printf 'larpcode-termux: %s\n' "$*"; }
warn() { printf 'larpcode-termux: WARNING: %s\n' "$*" >&2; }
die()  { printf 'larpcode-termux: ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- environment
[ -n "${PREFIX:-}" ] && case "$PREFIX" in
  *com.termux*) ;;
  *) PREFIX="";;
esac
if [ -z "${PREFIX:-}" ]; then
  case "$(uname -o 2>/dev/null || uname -s)" in
    *Android*|Termux) PREFIX="/data/data/com.termux/files/usr";;
    *) die "this installer targets Termux (Android). Run it from Termux, not a desktop Linux.";;
  esac
fi

ARCH="$(uname -m)"
[ "$ARCH" = "aarch64" ] || die "unsupported architecture '$ARCH' — the native bionic build currently ships aarch64 only."

command -v curl >/dev/null 2>&1 || die "curl is missing. Run: pkg install curl"

PY="$(command -v python3 || command -v python || true)"
[ -n "$PY" ] || die "python3 is missing. Run: pkg install python"

VERSION="${1:-${LARPCODE_TERMUX_VERSION:-}}"
if [ -z "$VERSION" ]; then
  VERSION="$("$PY" - "$DEFAULT_VERSION" <<'PY' 2>/dev/null || echo "$DEFAULT_VERSION"
import json, sys, urllib.request
reg = json.load(urllib.request.urlopen(
    "https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/config/larpcode.json",
    timeout=15))
print(max(reg["releases"], key=lambda v: tuple(map(int, v.split(".")))))
PY
)"
fi
say "installing LarpCode $VERSION for Termux ($ARCH)"

BIN_DIR="$PREFIX/bin"
RUNTIME_DIR="$PREFIX/opt/larpcode"
RUNTIME="$RUNTIME_DIR/larpcode"
mkdir -p "$BIN_DIR" "$RUNTIME_DIR"

install_runtime() {
  src="$1"
  cp "$src" "$RUNTIME.tmp" || die "cannot write $RUNTIME_DIR"
  mv -f "$RUNTIME.tmp" "$RUNTIME"
  chmod 0755 "$RUNTIME"
}

install_launcher() {
  # Prefer the maintained launcher from the repo; fall back to a generated one.
  if curl -fsSL "$RAW/scripts/larpcode-launcher.sh" -o "$BIN_DIR/larpcode" 2>/dev/null; then
    sed -i "s#@LARPCODE_RUNTIME@#$RUNTIME#g" "$BIN_DIR/larpcode"
  else
    printf '#!/%s/bin/sh\nexec "%s" "$@"\nrc=$?\nexit $rc\n' "$PREFIX" "$RUNTIME" > "$BIN_DIR/larpcode"
  fi
  chmod 0755 "$BIN_DIR/larpcode"
}

# ---------------------------------------------------------------- 1. prebuilt
if [ -z "${LARPCODE_TERMUX_FORCE_BUILD:-}" ]; then
  ASSET="larpcode-android-$VERSION-aarch64"
  say "looking for a prebuilt binary: $ASSET"
  TMPBIN="$(mktemp "$PREFIX/tmp/larpcode.XXXXXX")"
  TRAPSIG="0"
  for URL in \
    "$GITHUB_RELEASES/latest/download/$ASSET" \
    "$GITHUB_RELEASES/download/android-v$VERSION/$ASSET"; do
    if curl -fsSL --retry 2 -o "$TMPBIN" "$URL"; then TRAPSIG="1"; break; fi
  done

  if [ "$TRAPSIG" = "1" ]; then
    say "downloaded, verifying sha256..."
    EXPECTED=""
    for URL in \
      "$GITHUB_RELEASES/latest/download/$ASSET.sha256" \
      "$GITHUB_RELEASES/download/android-v$VERSION/$ASSET.sha256"; do
      EXPECTED="$(curl -fsSL --retry 2 "$URL" 2>/dev/null | cut -d' ' -f1 || true)"
      [ -n "$EXPECTED" ] && break
    done
    ACTUAL="$(sha256sum "$TMPBIN" | cut -d' ' -f1)"
    if [ -z "$EXPECTED" ]; then
      warn "no .sha256 asset found; skipping checksum gate"
    elif [ "$ACTUAL" != "$EXPECTED" ]; then
      die "sha256 mismatch: expected $EXPECTED, got $ACTUAL"
    fi
    install_runtime "$TMPBIN"
    rm -f "$TMPBIN"
    install_launcher
    say "installed prebuilt larpcode $VERSION (sha256 ${ACTUAL%${ACTUAL#????????????????????????????????}}...)"
  else
    rm -f "$TMPBIN"
    say "no prebuilt binary yet — building on device instead"
  fi
fi

# ---------------------------------------------------------------- 2. on-device
if [ ! -x "$RUNTIME" ]; then
  say "on-device build: need ~1.5 GB free space and a network connection"
  FREE_MB="$(df -Pk "$PREFIX" 2>/dev/null | tail -1 | awk '{print int($4/1024)}')"
  [ "${FREE_MB:-9999}" -lt 1200 ] && warn "only ${FREE_MB:-?} MB free — the build may run out of space"

  WORK="$HOME/.larpcode-termux"
  mkdir -p "$WORK"
  if [ ! -d "$WORK/LarpCode-termux" ]; then
    say "fetching the LarpCode-termux build tree..."
    curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" \
      | tar -xz -C "$WORK" || die "cannot fetch the build tree"
    mv "$WORK/LarpCode-termux-main" "$WORK/LarpCode-termux" 2>/dev/null || true
  fi
  BUILDDIR="$WORK/LarpCode-termux"
  [ -f "$BUILDDIR/tools/transplant/transplant.py" ] || die "build tree incomplete: $BUILDDIR"

  say "downloading LarpCode $VERSION (release asset, sha256-verified)..."
  SRC="$(bash "$BUILDDIR/scripts/fetch-source.sh" "$VERSION" | tail -1)" \
    || die "source download failed"

  say "running the transplant pipeline (this can take a few minutes)..."
  # NOTE: no --no-execve here: on a real device the pipeline executes the
  # product and asserts the version string — the strongest possible check.
  # (transplant.py auto-skips the execve gate on hosts that cannot run
  # aarch64 ELFs, so the same command is safe on any host.)
  ( cd "$BUILDDIR" && "$PY" tools/transplant/transplant.py all \
      --ver "$VERSION" --src "$SRC" ) || die "transplant pipeline failed"

  REVIVED="$BUILDDIR/artifacts/transplant/$VERSION/larpcode-native-revived"
  [ -f "$REVIVED" ] || die "pipeline produced no binary"
  install_runtime "$REVIVED"
  install_launcher
  say "on-device build complete"
fi

# ---------------------------------------------------------------- 3. smoke test
say "smoke test: larpcode --version"
if OUT="$("$BIN_DIR/larpcode" --version 2>&1)"; then
  printf '%s\n' "$OUT"
  case "$OUT" in
    *"$VERSION"*) say "version string matches: OK";;
    *) warn "runtime answered but did not print $VERSION: $(printf '%s' "$OUT" | head -1)";;
  esac
else
  warn "smoke test failed to execute — see docs/verification.md for troubleshooting"
  printf '%s\n' "$OUT" >&2
fi

cat <<EOF

LarpCode $VERSION is installed.

  Start the TUI:        larpcode
  Headless server:      larpcode serve
  Diagnostics:          larpcode doctor

Optional — WARP/Tor network egress helpers (wgcf, wireproxy, usque):
  curl -fsSL $RAW/helpers/install-warp-helpers.sh | sh
(see helpers/README.md for Tor, xray, cloudflared and alternatives)

Docs: https://github.com/$REPO#readme
EOF
