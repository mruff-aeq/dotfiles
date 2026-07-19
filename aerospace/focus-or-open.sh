#!/bin/bash
# focus-or-open.sh <bundle-id> <app-name>
# If the app already has a window, focus it (switching workspace if needed).
# Otherwise launch it and let the on-window-detected rules place it.
set -eu

bundle_id="$1"
app_name="$2"

win_id="$(aerospace list-windows --all --format '%{window-id}|%{app-bundle-id}' \
  | awk -F'|' -v b="$bundle_id" '$2 == b { print $1; exit }')"

if [ -n "$win_id" ]; then
  aerospace focus --window-id "$win_id"
else
  open -a "$app_name"
fi
