# sticky-timer

A sticky, always-on-top countdown timer built with Godot 4.

Pick a duration, press Start, and a frameless circular timer floats above your
windows until the time runs out — then it plays your chosen sound and returns
to the setup screen.

## Features

- Always-on-top, borderless widget (220×220 by default, freely resizable)
- Elliptical progress ring that depletes clockwise, showing `Xm` / `Xs`
- Pause / Resume / Stop controls
- Sound alerts: bundled defaults, discovered system sounds, or your own files
- Configurable vim-style keybinds (stored in a plain INI file)
- Cross-platform: Linux, Windows, macOS

## Getting started

Requires [Godot 4.6](https://godotengine.org/download) or newer.

```sh
# run from the project directory
godot --path .

# or open the project in the Godot editor and press F5
godot -e --path .
```

Standalone binaries can be exported with the included presets
(Linux / Windows / macOS under `export_presets.cfg`) — install the matching
Godot export templates, then export from the editor or:

```sh
mkdir -p build
godot --headless --path . --export-release "Linux" build/sticky-timer.x86_64
```

Tip: if the transparent window shows black corners under Wayland, launch with
`godot --display-driver wayland --path .`.

## Usage

**Setup screen** — type a whole number of minutes (1–120) or use the
`<` / `>` arrows to step ±5 minutes (never below 5, never above 120), then
press **Start**. The speaker icon opens the sound settings, `X` quits.

**Timer screen** — just the circle: the ring depletes clockwise, the number
counts down in minutes (`10m`) and switches to seconds inside the last minute
(`45s`). Pause dims the ring and turns into Resume; Stop returns to the setup
screen. Drag the window with your window manager (e.g. `SUPER` + left-drag on
Hyprland) and resize it freely — the ellipse adapts, and each screen remembers
its own size (minimum 125×125 while counting, 220×220 on the setup screen).

**Timer end** — the confirmed sound plays once and the app returns to the
setup screen.

**Sounds** — the picker lists bundled defaults, sounds found on your system
(freedesktop theme on Linux, `C:\Windows\Media` on Windows; macOS system
sounds use a format Godot cannot read, so only bundled + custom sounds are
available there), and your own imports. Click an entry to select it,
▶ previews it (restarting on repeat), `+` imports a custom audio file
(`.ogg` / `.oga` / `.wav` / `.mp3` — it gets copied into the app's data
folder), and the blue ✓ confirms the selection. Double-clicking an entry
confirms and plays it in one go.

Your last duration and confirmed sound are remembered between sessions.

## Keybinds

| Context | Key | Action |
|---|---|---|
| Setup | `h` / `l` | −5 / +5 minutes (vim count prefix: `3l` = +15) |
| Setup | `s` | Start |
| Setup | `\` | Sound settings |
| Setup | `ESC` | Quit |
| Timer | `Space` | Pause / Resume |
| Timer | `s` | Stop |
| Sounds | `j` / `k` | Move selection down / up |
| Sounds | `Space` | Confirm selected sound |
| Sounds | `p` | Play selected sound |
| Sounds | `+` | Add custom sound |
| Sounds | `Ctrl+O` | Back |
| Anywhere | Arrow keys | Move window 10 px per press (count prefix works) |
| Anywhere | Hold arrow | Move continuously at 300 px/s |
| Anywhere | `Shift+0` | Center window on screen |

## Customizing keybinds

Keybinds live in the `[keybinds]` section of the settings INI:

- Linux: `~/.local/share/godot/app_userdata/sticky-timer/settings.cfg`
- Windows: `%APPDATA%\Godot\app_userdata\sticky-timer\settings.cfg`
- macOS: `~/Library/Application Support/Godot/app_userdata/sticky-timer/settings.cfg`

Syntax is `Action=Modifier+...+KeyName` (case-insensitive), for example:

```ini
[keybinds]

timer_pause_resume=Space
timer_stop=S
sound_back=Ctrl+O
move_center=Shift+0
sound_add=Plus
```

`Plus` is an alias for the `+` / `=` key (matched with or without Shift).
Any unknown key name falls back to that action's default. Changes are read
once at startup — restart the app to apply them.

## License

This project is licensed under the [MIT License](LICENSE).

The bundled sounds (`assets/sounds/`) come from the
[freedesktop sound theme](https://people.freedesktop.org/~mccann/dist/) and are
provided under their own license — see `assets/sounds/ATTRIBUTION`.
