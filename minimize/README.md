# Minimize

Adds a "minimize" function to Noctalia v5 on **Hyprland**.

Hyprland has no native minimize. This plugin parks a window on a chosen workspace
(by default the hidden `special:minimized`) and brings it back on demand. It
provides a bar widget, a launcher provider, and IPC commands you can bind to keys
or to title-bar buttons (see [hyprbars](#title-bar-button-with-hyprbars)).

- Plugin id: `DRIVANnega/minimize`
- Plugin API level: `3`
- Compositor: Hyprland only

## Requirements

| Requirement | Why |
| --- | --- |
| Noctalia v5 (plugin API 3 or newer) | host shell |
| Hyprland 0.57 or newer, Lua config | the default commands use the Lua dispatch form `hyprctl dispatch 'hl.dsp...'` |
| `hyprctl` on `PATH` | used to list, move and focus windows (declared in `dependencies`) |
| [hyprbars](https://github.com/hyprwm/hyprland-plugins) (optional) | only needed for a minimize button in window title bars |

Tested with Noctalia v5.4.0 and Hyprland 0.57.

## Install

Manual install:

```sh
mkdir -p ~/.local/share/noctalia/plugins
cp -r minimize ~/.local/share/noctalia/plugins/
noctalia msg plugins enable DRIVANnega/minimize
noctalia msg config-reload
```

The folder must be named `minimize` and contain `plugin.toml` directly inside it.

From a source repo, add the repo as a plugin source, then enable the plugin in
Settings -> Plugins:

```sh
noctalia msg plugins source add <name> git <repo-url>
noctalia msg plugins enable DRIVANnega/minimize
```

## Entries

| Entry | Kind | Purpose |
| --- | --- | --- |
| `DRIVANnega/minimize:service` | service | owns all window logic, tracks minimized windows |
| `DRIVANnega/minimize:minimized` | bar widget | shows how many windows are minimized |
| `DRIVANnega/minimize:restore` | launcher provider | prefix `/min`, lists minimized windows |

Place the widget on a bar with type `DRIVANnega/minimize:minimized`.

### Bar widget

| Gesture | Action |
| --- | --- |
| left click | restore the most recently minimized window |
| right click | restore all minimized windows |
| middle click | minimize the focused window |

The tooltip lists the minimized windows.

### Launcher

Type `/min` to list minimized windows. Select one to restore it.

## IPC commands

The service is a singleton, so address it with `all`:

| Command | Effect |
| --- | --- |
| `noctalia msg plugin DRIVANnega/minimize:service all minimize` | minimize the focused window |
| `noctalia msg plugin DRIVANnega/minimize:service all restore` | restore the most recently minimized window |
| `noctalia msg plugin DRIVANnega/minimize:service all restore 0xADDRESS` | restore one specific window |
| `noctalia msg plugin DRIVANnega/minimize:service all restore-all` | restore every minimized window |
| `noctalia msg plugin DRIVANnega/minimize:service all refresh` | re-read the list of minimized windows |

### Keybinds (`hyprland.lua`)

```lua
local svc = "noctalia msg plugin DRIVANnega/minimize:service all"
hl.bind("SUPER + M",         hl.dsp.exec_cmd(svc .. " minimize"))
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd(svc .. " restore"))
hl.bind("SUPER + ALT + M",   hl.dsp.exec_cmd(svc .. " restore-all"))
```

Adjust the key strings to match your own binds.

## Settings

Plugin-level settings, under Settings -> Plugins -> Minimize (the gear on the plugin's row):

| Setting | Default | Description |
| --- | --- | --- |
| Workspace for minimized windows (`park_workspace`) | `special:minimized` | Where minimized windows go. `special:<name>` is hidden. A normal workspace such as `4` or `name:minimized` is shown by your bar's workspace indicator. |
| Refresh interval (`poll_ms`) | `1500` | How often the list of minimized windows is refreshed, in milliseconds (500-10000). |
| Minimize command (`minimize_cmd`, advanced) | Lua `hl.dsp.window.move` to `{park}`, `follow = false` | Shell command used to minimize a window. Placeholders: `{addr}` (window address), `{park}` (the workspace above). |
| Restore command (`restore_cmd`, advanced) | Lua `hl.dsp.window.move` to `+0`, then `hl.dsp.focus` | Shell command used to restore a window. Placeholder: `{addr}`. |

Bar widget setting:

| Setting | Default | Description |
| --- | --- | --- |
| Hide when nothing is minimized (`hide_when_empty`) | off | Hides the widget while no window is minimized. |

### Showing minimized windows in the bar's workspace indicator

A special workspace is not drawn by workspace indicators. To see parked windows in
your bar, set the workspace setting to a normal workspace and make it persistent so
it shows even when empty:

```lua
hl.workspace_rule({ workspace = "4", monitor = "DP-1", persistent = true })
```

Then set "Workspace for minimized windows" to `4`. Anything on that workspace counts
as minimized, so keep it for parked windows only.

## Title-bar button with hyprbars

Hyprland draws no window buttons by default. To get a minimize button in each
window's title bar, use the `hyprbars` plugin from
[hyprland-plugins](https://github.com/hyprwm/hyprland-plugins).

Requirements:

- the hyprland-plugins release that matches your Hyprland version (0.57 for 0.57)
- Hyprland's Lua config (the `hl.plugin.hyprbars` API below)
- hyprbars installed and loaded; follow the hyprland-plugins README for your version
  (usually via `hyprpm`)

Add the button to `hyprland.lua`:

```lua
hl.config({
    plugin = {
        hyprbars = {
            bar_height = 20,
        },
    },
})

hl.plugin.hyprbars.add_button({
    bg_color = "rgb(eeee11)",
    fg_color = "rgb(000000)",
    size = 10,
    icon = "_",
    action = "noctalia msg plugin DRIVANnega/minimize:service all minimize",
})
```

A hyprbars button cannot tell the plugin which window was clicked, so the button
minimizes the **focused** window. Clicking a window's bar normally focuses it first.
If the button order is not what you want, swap the order of your `add_button` calls.

## Troubleshooting

- **Nothing happens when minimizing.** Run the command by hand with a window focused:
  `hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })'`.
  If it errors, your Hyprland version expects a different syntax; edit the minimize and
  restore commands in the advanced settings.
- **Plugin is not listed.** Check the folder name is `minimize`, `plugin.toml` sits
  directly inside it, then run `noctalia msg plugins list` and `noctalia msg config-reload`.
- **Restored window is not focused.** Adjust the focus part of the restore command.

## License

MIT
