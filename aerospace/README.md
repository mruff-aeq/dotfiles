# AeroSpace config

[AeroSpace](https://github.com/nikitabobko/AeroSpace) setup for macOS: floating by
default, apps pinned to workspaces, workspaces pinned to monitors, and one keystroke
to bring up a whole group of apps.

## Install

```sh
ln -sf "$PWD/aerospace.toml" ~/.aerospace.toml
mkdir -p ~/.config/aerospace
ln -sf "$PWD/focus-or-open.sh"   ~/.config/aerospace/focus-or-open.sh
ln -sf "$PWD/open-workspace.sh"  ~/.config/aerospace/open-workspace.sh
aerospace reload-config
```

Then edit the monitor names in `[workspace-to-monitor-force-assignment]` to match
your own — `aerospace list-monitors` prints them.

## Layout

| Workspace | Apps    | Monitor  |
| --------- | ------- | -------- |
| 1         | Brave   | external |
| 2         | Firefox | external |
| 3         | Chrome  | external |
| 4         | Ghostty | built-in |

A workspace lives on exactly one monitor, so splitting apps across screens means
giving them separate workspaces. Group 1 spans workspaces 1 and 4 for that reason.

## Keys

Three bindings, nothing else. `alt` is how AeroSpace spells the Option (⌥) key.

| Key        | Action                        |
| ---------- | ----------------------------- |
| `Option+1` | Brave (external) + Ghostty (built-in) |
| `Option+2` | Firefox (external)            |
| `Option+3` | Chrome (external)             |

Each one minimizes everything first, then brings its group up. No keys for moving
windows between workspaces or toggling float — use `aerospace move-node-to-workspace N`
and `aerospace layout floating tiling` from a terminal if you need them.

## Scripts

**`open-workspace.sh <group>`** — the group launcher:

1. Minimizes every window of every app, unconditionally, via System Events.
2. Launches any group app that isn't already open.
3. Polls until each app is back, then moves it to its assigned workspace and
   re-floats it.

Step 1 deliberately does **not** use `aerospace macos-native-minimize`. AeroSpace
sometimes stops tracking a window — notably after a minimize/restore round trip —
and `list-windows --all` then omits it, leaving a window visible on screen that
never gets minimized. Asking macOS directly catches those.

**`focus-or-open.sh <bundle-id> <app-name>`** — focuses the app's existing window
(switching workspace automatically), or launches it if there is none. Not bound to
any key; kept for use from a terminal or if you want per-app bindings back.

Step 3 is not optional. Un-minimizing a window fires neither `on-window-detected`
nor the floating rule, so restored windows come back **tiled** and on **whatever
workspace is focused** at that moment. The poll waits for the apps to actually
appear rather than exiting the first time nothing looks misplaced — before an app
finishes restoring, "nothing misplaced" is trivially true.

Minimized windows drop out of `aerospace list-windows` entirely, and
`aerospace focus --window-id` on one fails with `doesn't belong to any monitor`.
That is why restore goes through `open -a`, which un-minimizes reliably.

## Adding an app

Get the bundle id:

```sh
osascript -e 'id of app "App Name"'
```

Add a `bundle-id|App Name|workspace` line to the group's `apps` block in
`open-workspace.sh`, and a matching `[[on-window-detected]]` rule in
`aerospace.toml` so fresh windows land there on their own.

## Known edges

- Apps with several windows: `open -a` restores one, so extras can stay in the Dock.
- A group app slower than ~10s to launch will outlast the poll and land tiled on the
  focused workspace. Raise `seq 1 20` in `open-workspace.sh` if that happens.
