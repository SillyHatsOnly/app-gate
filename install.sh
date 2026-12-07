#!/usr/bin/env bash
# Fresh-system installer for app-gate + tg-gate + optional PC curfew.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
UNIT_DIR="$HOME/.config/systemd/user"
WITH_CURFEW=1

for arg in "$@"; do
  case "$arg" in
    --no-curfew) WITH_CURFEW=0 ;;
    -h|--help)
      echo "Usage: ./install.sh [--no-curfew]"
      exit 0
      ;;
  esac
done

chmod +x "$ROOT/bin/app-gate" "$ROOT/bin/tg-gate" \
  "$ROOT/bin/pc-curfew-warn" "$ROOT/bin/pc-curfew-poweroff" \
  "$ROOT/install.sh"
mkdir -p "$BIN"

ln -sfn "$ROOT/bin/app-gate" "$BIN/app-gate"
ln -sfn "$ROOT/bin/tg-gate" "$BIN/tg-gate"
ln -sfn "$ROOT/bin/pc-curfew-warn" "$BIN/pc-curfew-warn"
ln -sfn "$ROOT/bin/pc-curfew-poweroff" "$BIN/pc-curfew-poweroff"

echo "Linked:"
echo "  $BIN/app-gate -> $ROOT/bin/app-gate"
echo "  $BIN/tg-gate  -> $ROOT/bin/tg-gate"
echo "  $BIN/pc-curfew-warn -> $ROOT/bin/pc-curfew-warn"
echo "  $BIN/pc-curfew-poweroff -> $ROOT/bin/pc-curfew-poweroff"
echo

if ! echo ":$PATH:" | grep -q ":$BIN:"; then
  echo "WARNING: $BIN is not on PATH."
  echo "Add this to ~/.bashrc (then open a new terminal):"
  echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
  echo
fi

if (( WITH_CURFEW )); then
  mkdir -p "$UNIT_DIR"
  for u in pc-curfew-warn.service pc-curfew-warn.timer \
           pc-curfew-poweroff.service pc-curfew-poweroff.timer; do
    cp "$ROOT/systemd/$u" "$UNIT_DIR/$u"
  done
  systemctl --user daemon-reload
  systemctl --user enable --now pc-curfew-warn.timer pc-curfew-poweroff.timer
  echo "Curfew timers enabled (warn 20:00, poweroff 20:05)."
  systemctl --user list-timers --all | grep pc-curfew || true
  echo
fi

cat <<EOF
Next steps (Telegram / tg-gate):

  1) Install Telegram Flatpak if needed:
       flatpak install flathub org.telegram.desktop

  2) Enable user systemd linger (so the timer runs after login):
       # usually already OK on desktop sessions
       systemctl --user status | head

  3) Install gate (desktop override + minutely timer + config):
       tg-gate install

  4) Lock the config against impulse edits:
       chmod 444 ~/.config/tg-gate/config
       sudo chattr +i ~/.config/tg-gate/config   # optional, stronger

  5) Check:
       tg-gate status

Optional (any other app via generic app-gate):

  app-gate install genymotion --from $ROOT/examples/genymotion.conf
  # edit paths in ~/.config/app-gate/apps/genymotion.conf first

Disable daily PC curfew:
  systemctl --user disable --now pc-curfew-warn.timer pc-curfew-poweroff.timer

Docs: $ROOT/README.md
EOF
