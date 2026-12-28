#!/usr/bin/env bash
# make-dist.sh — stage the distributable release assets for one version.
#
# Usage: scripts/make-dist.sh VERSION
#
# Produces dist/:
#   larpcode-android-<ver>-aarch64            (the revived binary, renamed)
#   larpcode-android-<ver>-aarch64.sha256
#   report-<ver>.json / verify-<ver>.json      (pipeline + structural evidence)
#   SHA256SUMS.txt                            (digests of every dist asset)
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VER="${1:?usage: make-dist.sh VERSION}"
ART="$REPO_ROOT/artifacts/transplant/$VER"
REVIVED="$ART/larpcode-native-revived"
DIST="$REPO_ROOT/dist"

die() { echo "make-dist: ERROR: $*" >&2; exit 1; }

[ -f "$REVIVED" ] || die "revived binary not found: $REVIVED (run the pipeline first)"
[ -f "$ART/report.json" ] || die "report not found: $ART/report.json"

mkdir -p "$DIST"
BIN_OUT="$DIST/larpcode-android-$VER-aarch64"
cp "$REVIVED" "$BIN_OUT"
chmod 0755 "$BIN_OUT"
sha256sum "$BIN_OUT" | sed "s#^$DIST/##" > "$BIN_OUT.sha256"
cp "$ART/report.json" "$DIST/report-$VER.json"
[ -f "$ART/verify.json" ] && cp "$ART/verify.json" "$DIST/verify-$VER.json" || true

(
  cd "$DIST"
  sha256sum \
    "larpcode-android-$VER-aarch64" \
    "larpcode-android-$VER-aarch64.sha256" \
    "report-$VER.json" \
    > SHA256SUMS.txt
  [ -f "verify-$VER.json" ] && sha256sum "verify-$VER.json" >> SHA256SUMS.txt || true
)

echo "make-dist: staged in $DIST:"
ls -la "$DIST"
