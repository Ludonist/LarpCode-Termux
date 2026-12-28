#!/usr/bin/env bash
# verify-artifact.sh — structural verification of a revived LarpCode android ELF.
#
# Usage: scripts/verify-artifact.sh VERSION [BINARY]
#
# Runs tools/transplant/verify_artifact.py against
# artifacts/transplant/<ver>/report.json (binary defaults to
# artifacts/transplant/<ver>/larpcode-native-revived). When the android Bun
# base is cached (artifacts/transplant/android-bun/bun-<ver>/bun) the strict
# base-preservation check is enabled automatically.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VER="${1:?usage: verify-artifact.sh VERSION [BINARY]}"
BINARY="${2:-$REPO_ROOT/artifacts/transplant/$VER/larpcode-native-revived}"
REPORT="$REPO_ROOT/artifacts/transplant/$VER/report.json"

[ -f "$REPORT" ] || { echo "verify-artifact: report not found: $REPORT" >&2; exit 1; }
[ -f "$BINARY" ] || { echo "verify-artifact: binary not found: $BINARY" >&2; exit 1; }

BASE="$(ls -d "$REPO_ROOT"/artifacts/transplant/android-bun/bun-*/ 2>/dev/null | head -1 || true)"
BASE_ARG=()
if [ -n "$BASE" ] && [ -f "$BASE/bun" ]; then
  BASE_ARG=(--base "$BASE/bun")
  echo "verify-artifact: base preservation check enabled against $BASE/bun"
fi

exec python3 "$REPO_ROOT/tools/transplant/verify_artifact.py" \
  --binary "$BINARY" --report "$REPORT" "${BASE_ARG[@]}"
