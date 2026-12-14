#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
HYPR_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
LOOKNFEEL="$HYPR_DIR/looknfeel.lua"
LINE='require("hypr.border_pulse")'

mkdir -p "$HYPR_DIR"
cp "$SCRIPT_DIR/hypr/border_pulse.lua" "$HYPR_DIR/border_pulse.lua"

if [[ -f "$LOOKNFEEL" ]]; then
  if ! grep -Fq "$LINE" "$LOOKNFEEL"; then
    printf '\n-- Theme-agnostic animated active window border (toggled from the top bar).\n%s\n' "$LINE" >> "$LOOKNFEEL"
  fi
else
  printf '%s\n' "$LINE" > "$LOOKNFEEL"
fi

if command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null 2>&1 || true
fi

echo "Installed border_pulse.lua into $HYPR_DIR and reloaded Hyprland."
