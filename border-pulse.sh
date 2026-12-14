#!/usr/bin/env bash
set -euo pipefail

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/toggles"
STATE_FILE="$STATE_DIR/border-pulse"
VALID_STYLES=(pulse halo orbit neon-orbit drift neon-drift rainbow solid)

enabled=0
style="pulse"

read_state() {
  enabled=0
  style="pulse"
  if [[ -f "$STATE_FILE" ]]; then
    while IFS='=' read -r k v; do
      case "$k" in
        enabled)
          [[ "$v" == "1" || "$v" == "true" ]] && enabled=1 || enabled=0
          ;;
        style)
          if is_valid_style "$v"; then
            style="$v"
          fi
          ;;
      esac
    done < "$STATE_FILE"
  fi
}

is_valid_style() {
  local target="${1:-}"
  for s in "${VALID_STYLES[@]}"; do
    [[ "$s" == "$target" ]] && return 0
  done
  return 1
}

write_state() {
  mkdir -p "$STATE_DIR"
  local tmp
  tmp="$(mktemp "$STATE_DIR/.border-pulse.XXXXXX")"
  printf 'enabled=%d\nstyle=%s\n' "$enabled" "$style" > "$tmp"
  mv -f "$tmp" "$STATE_FILE"
}

reload_hypr() {
  if command -v hyprctl >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
  fi
}

print_status() {
  local enabled_json="false"
  [[ "$enabled" -eq 1 ]] && enabled_json="true"
  printf '{"enabled":%s,"style":"%s"}\n' "$enabled_json" "$style"
}

read_state

action="${1:-status}"
case "$action" in
  status)
    print_status
    ;;
  toggle)
    if [[ "$enabled" -eq 1 ]]; then
      enabled=0
    else
      enabled=1
    fi
    write_state
    reload_hypr
    print_status
    ;;
  set)
    target="${2:-}"
    if [[ "$target" == "off" ]]; then
      enabled=0
    elif is_valid_style "$target"; then
      enabled=1
      style="$target"
    else
      printf 'Invalid style: %s\n' "$target" >&2
      exit 1
    fi
    write_state
    reload_hypr
    print_status
    ;;
  cycle)
    if [[ "$enabled" -eq 0 ]]; then
      enabled=1
    else
      local_idx=0
      for i in "${!VALID_STYLES[@]}"; do
        if [[ "${VALID_STYLES[$i]}" == "$style" ]]; then
          local_idx=$(( (i + 1) % ${#VALID_STYLES[@]} ))
          break
        fi
      done
      style="${VALID_STYLES[$local_idx]}"
    fi
    write_state
    reload_hypr
    print_status
    ;;
  *)
    printf 'Usage: %s [status|toggle|set <off|pulse|halo|orbit|drift|solid>|cycle]\n' "$0" >&2
    exit 1
    ;;
esac
