#!/usr/bin/env bash
# Disposable X11 fixture screenshots, never the user's desktop.
set -euo pipefail
out="$(realpath -m "${1:-qa-screenshots}")"
mkdir -p "$out"
package="$(nix build --no-update-lock-file --no-link --print-out-paths .#default)"
scratch="$(mktemp -d)"
xvfb_pid=""
app_pid=""
cleanup() {
  if [[ -n "$app_pid" ]]; then kill "$app_pid" 2>/dev/null || true; wait "$app_pid" 2>/dev/null || true; fi
  if [[ -n "$xvfb_pid" ]]; then kill "$xvfb_pid" 2>/dev/null || true; wait "$xvfb_pid" 2>/dev/null || true; fi
  rm -rf "$scratch"
}
trap cleanup EXIT
export HOME="$scratch/home" XDG_CONFIG_HOME="$scratch/config" XDG_STATE_HOME="$scratch/state"
export XDG_CACHE_HOME="$scratch/cache" XDG_RUNTIME_DIR="$scratch/runtime"
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
unset DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS
export GDK_BACKEND=x11 GSK_RENDERER=cairo GTK_A11Y=none
# Allocate an unused display; avoid capturing a host desktop.
Xvfb -displayfd 3 -screen 0 1440x900x24 -nolisten tcp 3>"$scratch/display" >"$out/xvfb.log" 2>&1 &
xvfb_pid=$!
for ((i=0; i<100; i++)); do
  [[ -s "$scratch/display" ]] && break
  kill -0 "$xvfb_pid"
  sleep 0.1
done
[[ -s "$scratch/display" ]]
export DISPLAY=":$(cat "$scratch/display")"
capture() {
  local name="$1" width="$2"
  shift 2
  "$package/bin/syntrava" "$@" >"$out/$name.log" 2>&1 &
  app_pid=$!
  local wid=""
  for ((i=0; i<100; i++)); do
    wid="$(xdotool search --onlyvisible --name '^Syntrava$' 2>/dev/null | head -n 1 || true)"
    [[ -n "$wid" ]] && break
    if ! kill -0 "$app_pid" 2>/dev/null; then cat "$out/$name.log"; return 1; fi
    sleep 0.1
  done
  [[ -n "$wid" ]]
  sleep 1
  magick import -window "$wid" "$out/$name.png"
  local actual_width actual_height colors
  read -r actual_width actual_height colors < <(magick identify -format '%w %h %k\n' "$out/$name.png")
  printf 'Captured %s: %sx%s colors=%s\n' "$name" "$actual_width" "$actual_height" "$colors"
  [[ "$actual_width" -ge "$((width - 32))" && "$actual_width" -le "$((width + 32))" ]]
  [[ "$actual_height" -ge 680 && "$actual_height" -le 800 && "$colors" -gt 20 ]]
  printf 'SYNTRAVA_SCREENSHOT PASS %s %sx%s colors=%s\n' "$name" "$actual_width" "$actual_height" "$colors"
  kill "$app_pid"
  wait "$app_pid" 2>/dev/null || true
  app_pid=""
  for ((i=0; i<50; i++)); do
    if ! xdotool search --onlyvisible --name '^Syntrava$' >/dev/null 2>&1; then return 0; fi
    sleep 0.1
  done
  echo "Previous fixture window did not close" >&2
  return 1
}
capture workspace-normal 1220
capture workspace-narrow 930 --narrow
