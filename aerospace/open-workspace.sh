#!/bin/bash
# open-workspace.sh <group>
# Launch every app in a group (skipping ones already open), pull stray windows
# onto their assigned workspace, then focus the group's primary workspace.
#
# Layout: one app per line, "<bundle-id>|<app-name>|<workspace>".
# Workspaces are pinned to monitors in ~/.aerospace.toml under
# [workspace-to-monitor-force-assignment], so the workspace decides the screen.
set -eu

group="$1"

# Step 1, unconditionally: minimize every window of every app, on every monitor.
#
# This goes through System Events rather than `aerospace macos-native-minimize`
# on purpose. AeroSpace sometimes stops tracking a window -- notably after a
# minimize/restore round trip -- and `list-windows --all` then omits it, so a
# window sitting in plain sight never gets minimized. System Events asks macOS
# itself, so it catches windows AeroSpace has lost.
osascript <<'APPLESCRIPT' >/dev/null 2>&1 || true
tell application "System Events"
  repeat with p in (every process whose visible is true and background only is false)
    try
      repeat with w in (every window of p)
        try
          set value of attribute "AXMinimized" of w to true
        end try
      end repeat
    end try
  end repeat
end tell
APPLESCRIPT

case "$group" in
  1) focus_ws=1
     apps='com.brave.Browser|Brave Browser|1
com.mitchellh.ghostty|Ghostty|4' ;;
  2) focus_ws=2
     apps='org.mozilla.firefox|Firefox|2' ;;
  3) focus_ws=3
     apps='com.google.Chrome|Google Chrome|3' ;;
  *) focus_ws="$group"
     apps='' ;;
esac

open_windows="$(aerospace list-windows --all --format '%{window-id}|%{workspace}|%{app-bundle-id}')"

while IFS='|' read -r bundle_id app_name target_ws; do
  [ -n "$bundle_id" ] || continue

  if printf '%s\n' "$open_windows" | awk -F'|' -v b="$bundle_id" '$3 == b { f=1 } END { exit !f }'; then
    # already running: pull any stray windows onto the app's workspace
    ids="$(printf '%s\n' "$open_windows" \
      | awk -F'|' -v b="$bundle_id" -v w="$target_ws" '$3 == b && $2 != w { print $1 }')"
    for id in $ids; do
      aerospace move-node-to-workspace --window-id "$id" "$target_ws"
    done
  else
    open -a "$app_name"
  fi
done <<< "$apps"

# Apps restored by `open -a` reappear on whatever workspace is focused, and
# un-minimizing fires neither on-window-detected nor the floating rule -- so
# poll until every group app is back, then place and float each window.
# Don't stop early on "nothing misplaced": that is also true before the apps
# have finished restoring.
want="$(printf '%s\n' "$apps" | cut -d'|' -f1 | grep -c . || true)"
for _ in $(seq 1 20); do
  sleep 0.5
  current="$(aerospace list-windows --all --format '%{window-id}|%{workspace}|%{app-bundle-id}')"
  found=0
  settled=1
  while IFS='|' read -r bundle_id app_name target_ws; do
    [ -n "$bundle_id" ] || continue
    ids="$(printf '%s\n' "$current" | awk -F'|' -v b="$bundle_id" '$3 == b { print $1 }')"
    [ -n "$ids" ] && found=$((found + 1))
    for id in $ids; do
      at="$(printf '%s\n' "$current" | awk -F'|' -v i="$id" '$1 == i { print $2 }')"
      if [ "$at" != "$target_ws" ]; then
        aerospace move-node-to-workspace --window-id "$id" "$target_ws"
        settled=0
      fi
      aerospace layout --window-id "$id" floating || true
    done
  done <<< "$apps"
  [ "$found" -ge "$want" ] && [ "$settled" -eq 1 ] && break
done

aerospace workspace "$focus_ws"
