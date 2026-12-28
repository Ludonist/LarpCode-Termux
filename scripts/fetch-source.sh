#!/usr/bin/env bash
# fetch-source.sh — download and SHA-256-verify the upstream LarpCode CLI asset.
#
# Usage: scripts/fetch-source.sh [VERSION]
#
# Resolves the asset URL + expected sha256 from config/larpcode.json (the
# verified release registry). For versions not yet in the registry it falls
# back to the official per-release SHA256SUMS asset and verifies against it.
#
# Output: artifacts/sources/<ver>/larpcode-linux-arm64 (prints the path on the
# last line).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VER="${1:-}"
OUT_BASE="${LARPCODE_TERMUX_SOURCES:-$REPO_ROOT/artifacts/sources}"

die() { echo "fetch-source: ERROR: $*" >&2; exit 1; }

command -v curl >/dev/null 2>&1 || die "curl is required"
command -v python3 >/dev/null 2>&1 || die "python3 is required"

if [ -z "$VER" ]; then
  VER="$(python3 - "$REPO_ROOT/config/larpcode.json" <<'PY'
import json, sys
reg = json.load(open(sys.argv[1]))
print(max(reg["releases"], key=lambda v: tuple(map(int, v.split(".")))))
PY
)"
  echo "fetch-source: no version given, using registry latest: $VER"
fi

OUT_DIR="$OUT_BASE/$VER"
OUT_FILE="$OUT_DIR/larpcode-linux-arm64"
mkdir -p "$OUT_DIR"

URL="$(python3 - "$REPO_ROOT/config/larpcode.json" "$VER" <<'PY'
import json, sys
reg = json.load(open(sys.argv[1]))
pat = reg["source_asset_pattern"]
print(pat.format(ver=sys.argv[2]))
PY
)"
SUMS_URL="$(python3 - "$REPO_ROOT/config/larpcode.json" "$VER" <<'PY'
import json, sys
reg = json.load(open(sys.argv[1]))
pat = reg["sha256sums_url_pattern"]
print(pat.format(ver=sys.argv[2]))
PY
)"

EXPECTED="$(python3 - "$REPO_ROOT/config/larpcode.json" "$VER" <<'PY'
import json, sys
reg = json.load(open(sys.argv[1]))
entry = reg.get("releases", {}).get(sys.argv[2], {})
print(entry.get("sha256", ""))
PY
)"

if [ -n "$EXPECTED" ] && [ -f "$OUT_FILE" ]; then
  ACTUAL="$(sha256sum "$OUT_FILE" | cut -d' ' -f1)"
  if [ "$ACTUAL" = "$EXPECTED" ]; then
    echo "fetch-source: $OUT_FILE already present and verified, skipping download"
    echo "$OUT_FILE"
    exit 0
  fi
fi

echo "fetch-source: downloading LarpCode $VER from"
echo "  $URL"
curl -fSL --retry 3 --retry-delay 2 -o "$OUT_FILE" "$URL" \
  || die "download failed: $URL"

if [ -z "$EXPECTED" ]; then
  echo "fetch-source: version $VER not in config/larpcode.json; verifying via upstream SHA256SUMS"
  SUMS_FILE="$OUT_DIR/SHA256SUMS"
  curl -fSL --retry 3 -o "$SUMS_FILE" "$SUMS_URL" \
    || die "cannot fetch SHA256SUMS: $SUMS_URL"
  EXPECTED="$(grep -E "larpcode-linux-arm64$" "$SUMS_FILE" | cut -d' ' -f1)"
  [ -n "$EXPECTED" ] || die "larpcode-linux-arm64 missing from upstream SHA256SUMS"
fi

ACTUAL="$(sha256sum "$OUT_FILE" | cut -d' ' -f1)"
if [ "$ACTUAL" != "$EXPECTED" ]; then
  rm -f "$OUT_FILE"
  die "sha256 mismatch for $OUT_FILE: expected $EXPECTED, got $ACTUAL"
fi
echo "fetch-source: sha256 OK ($ACTUAL)"
echo "$OUT_FILE"
