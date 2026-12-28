#!/usr/bin/env sh
# install-warp-helpers.sh — the WARP/Tor egress helpers LarpCode needs on Termux.
#
#   curl -fsSL https://raw.githubusercontent.com/Ludonist/LarpCode-termux/main/helpers/install-warp-helpers.sh | sh
#
# Installs the exact helper versions LarpCode pins in its own dependency
# manifest (packages/util/src/larpcode-egress-manifest.ts), sha256-verified:
#
#   wireproxy 1.1.3  — userspace WireGuard proxy (WARP tunnel transport)
#   wgcf 2.3.1       — Cloudflare WARP account/profile generator
#   usque 5.0.0      — WARP MASQUE protocol registration/transport
#
# All three ship official static linux/arm64 builds that run natively on
# Termux (no glibc, no root). Option: --tor also installs Tor from the Termux
# package repository for the Tor egress route.
set -u

PINS='
wireproxy|1.1.3|https://github.com/windtf/wireproxy/releases/download/v1.1.3/wireproxy_linux_arm64.tar.gz|370e00bd2167960d1ecd1c3c1439715bbaa94a0a110a2040468670c9af6021b6|tar
wgcf|2.3.1|https://github.com/ViRb3/wgcf/releases/download/v2.3.1/wgcf_2.3.1_linux_arm64|710ab2d8ac145d81a4cf0c11bdb0e05914f77ae2a45f67b87e718d84b4cb7301|file
usque|5.0.0|https://github.com/Diniboy1123/usque/releases/download/v5.0.0/usque_5.0.0_linux_arm64.zip|8139041c0eaf372c2dd5408c3be0bfee56b736d50aba4d03ef1856b135783531|zip
'

say() { printf 'warp-helpers: %s\n' "$*"; }
die() { printf 'warp-helpers: ERROR: %s\n' "$*" >&2; exit 1; }

[ -n "${PREFIX:-}" ] || case "$(uname -o 2>/dev/null || uname -s)" in
  *Android*|Termux) PREFIX="/data/data/com.termux/files/usr";;
  *) die "this script targets Termux.";;
esac
[ "$(uname -m)" = "aarch64" ] || die "unsupported architecture (need aarch64)"
command -v curl >/dev/null 2>&1 || die "curl is missing. Run: pkg install curl"
command -v sha256sum >/dev/null 2>&1 || die "sha256sum is missing. Run: pkg install coreutils"

HELPERS_DIR="$PREFIX/opt/larpcode-helpers"
mkdir -p "$HELPERS_DIR" "$PREFIX/bin"
TMP="$(mktemp -d "${TMPDIR:-$PREFIX/tmp}/warp-helpers.XXXXXX")"

fetch() { # name version url sha256 kind
  _name="$1"; _ver="$2"; _url="$3"; _sha="$4"; _kind="$5"
  say "downloading $_name $_ver..."
  curl -fsSL --retry 3 -o "$TMP/$_name.download" "$_url" || die "download failed: $_name"
  _actual="$(sha256sum "$TMP/$_name.download" | cut -d' ' -f1)"
  [ "$_actual" = "$_sha" ] || die "$_name sha256 mismatch: expected $_sha, got $_actual"
  say "$_name sha256 OK"

  case "$_kind" in
    file)
      cp "$TMP/$_name.download" "$HELPERS_DIR/$_name";;
    tar)
      tar -xzf "$TMP/$_name.download" -C "$TMP" "$_name" 2>/dev/null \
        || tar -xzf "$TMP/$_name.download" -C "$TMP"
      [ -f "$TMP/$_name" ] || die "$_name not found in archive"
      cp "$TMP/$_name" "$HELPERS_DIR/$_name";;
    zip)
      # unzip via python3 (no unzip package dependency)
      python3 - "$TMP/$_name.download" "$TMP" "$_name" <<'PY' || die "cannot extract $_name (python3 required)"
import sys, zipfile, os, shutil
zf = zipfile.ZipFile(sys.argv[1])
for member in zf.namelist():
    base = os.path.basename(member)
    if base == sys.argv[3]:
        with zf.open(member) as src, open(os.path.join(sys.argv[2], base), "wb") as dst:
            shutil.copyfileobj(src, dst)
        sys.exit(0)
sys.exit(1)
PY
      cp "$TMP/$_name" "$HELPERS_DIR/$_name";;
  esac
  chmod 0755 "$HELPERS_DIR/$_name"
  ln -sf "$HELPERS_DIR/$_name" "$PREFIX/bin/$_name"
  say "installed: $PREFIX/bin/$_name -> $HELPERS_DIR/$_name"
}

echo "$PINS" | while IFS='|' read -r name ver url sha kind; do
  [ -n "$name" ] || continue
  fetch "$name" "$ver" "$url" "$sha" "$kind"
done

# Tor route (optional)
if [ "${1:-}" = "--tor" ]; then
  say "installing Tor from the Termux repository..."
  pkg install -y tor || die "pkg install tor failed"
fi

rm -rf "$TMP"

cat <<EOF

WARP helpers installed (versions pinned by LarpCode's egress manifest).

LarpCode finds them on PATH; if you prefer explicit env vars, add to ~/.bashrc:

  export LARPCODE_WIREPROXY_BIN=$HELPERS_DIR/wireproxy
  export LARPCODE_WGCF_BIN=$HELPERS_DIR/wgcf
  export LARPCODE_USQUE_BIN=$HELPERS_DIR/usque
  [ -x $PREFIX/bin/tor ] && export LARPCODE_TOR_BIN=$PREFIX/bin/tor

Then inside LarpCode:  Settings -> Network -> WARP   (or: larpcode egress mode warp)
Check readiness any time:                       larpcode doctor
EOF
