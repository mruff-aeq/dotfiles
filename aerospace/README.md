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

`alt` is Option (⌥).

| Key             | Action                                            |
| --------------- | ------------------------------------------------- |
| `alt-1..0`      | switch workspace                                  |
| `alt-shift-1..0`| move focused window to workspace                  |
| `alt-cmd-1/2/3` | open + gather a whole app group, minimize the rest |
| `alt-enter`     | focus or launch Ghostty                           |
| `alt-b/f/c`     | focus or launch Brave / Firefox / Chrome          |
| `alt-shift-space` | toggle floating ↔ tiling                        |

## Scripts

**`focus-or-open.sh <bundle-id> <app-name>`** — focuses the app's existing window
(switching workspace automatically), or launches it if there is none. Pressing the
same key twice returns to the app instead of spawning duplicates.

**`open-workspace.sh <group>`** — the group launcher:

1. Minimizes every window, unconditionally.
2. Launches any group app that isn't already open.
3. Polls until each app is back, then moves it to its assigned workspace and
   re-floats it.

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
