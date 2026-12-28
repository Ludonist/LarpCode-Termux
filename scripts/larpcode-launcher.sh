#!/data/data/com.termux/files/usr/bin/sh
# larpcode-launcher.sh — Termux launcher shim for the transplanted LarpCode runtime.
#
# Installed as $PREFIX/bin/larpcode next to the native runtime in
# $PREFIX/opt/larpcode/larpcode. Adapted from the opencode-termux launcher:
# restores the terminal after a crash (TUI alt-screen + sane modes) and clears
# stale state locks. @LARPCODE_RUNTIME@ is replaced by install.sh.
set -u

LARPCODE_RUNTIME="@LARPCODE_RUNTIME@"

cleanup_tty_full() {
  if [ -t 1 ]; then
    printf '\033[?1049l\033\033' >/dev/tty 2>/dev/null || true
  fi
  if command -v stty >/dev/null 2>&1; then stty sane 2>/dev/null || true; fi
  if command -v tput >/dev/null 2>&1; then tput rmcup >/dev/tty 2>/dev/null || true; fi
}

cleanup_tty_soft() {
  if command -v stty >/dev/null 2>&1; then stty sane 2>/dev/null || true; fi
  if [ -t 1 ]; then
    printf '\033\033' >/dev/tty 2>/dev/null || true
  fi
}

trap 'cleanup_tty_full; exit 130' INT TERM HUP QUIT

if [ ! -x "$LARPCODE_RUNTIME" ]; then
  echo "larpcode: runtime not found: $LARPCODE_RUNTIME" >&2
  exit 1
fi

"$LARPCODE_RUNTIME" "$@"
rc=$?
if [ "$rc" -eq 0 ]; then
  cleanup_tty_soft
else
  cleanup_tty_full
fi
exit "$rc"
