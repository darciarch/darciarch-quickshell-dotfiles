# Quickshell dotfiles

A desktop shell for [Hyprland](https://hyprland.org), written in QML with
[Quickshell](https://quickshell.org). One thin bar at the top; everything else drops down
from it as a panel. The colours of the whole shell are taken from the wallpaper.

![Time and weather panel](assets/screenshots/hero.webp)

> Design inspired by [Serpantinum](https://serpantinum.dev) by Illia Miroshnichenko.
> See [Credits](#credits).

## The bar

<img src="assets/screenshots/bar.webp" alt="The bar: left, middle and right" width="552">

- **Left**: clock and date, then the app in front (opens the screen time). On an empty
  workspace it says so.
- **Middle**: a live miniature of the workspace grid. The current row shows its numbers,
  the rows above and below are dots that light up when a window is there. Click to go
  there, scroll for the next used workspace, right click for the map.
- **Right**: what is playing (the cover spins, three bars dance with the music, right
  click to pause), a stopwatch, CPU or RAM load only when the machine is struggling,
  focus, brightness and volume (scroll to change), Wi-Fi and Bluetooth, the battery
  drawn to scale, and the notification bell, which rings when something comes in.
- On an empty workspace the bar's background fades away and only the wallpaper is left.
- Volume and brightness changes show as a line across the whole screen that fills like a
  water level.

## Panels

Click an item in the bar and its panel drops down, joined to the bar with concave
corners. Escape or a click elsewhere closes it. Only one panel is open at a time.

**Time** (at the top): calendar with ISO week numbers, and the weather as a tilted 24 hour
dial: midday at the front, night at the back, a forecast every three hours and the sun
where the day is now. Seven days ahead; click the place to change it.

![Workspace map](assets/screenshots/map.webp)

**Map**: the whole 2D workspace grid with every window drawn where it is.

| | |
|---|---|
| ![Screen time](assets/screenshots/usage.webp) | ![Media](assets/screenshots/media.webp) |
| **Screen time**: seconds in front of each app per day. Nothing is counted after two minutes without input. Day, week and month. | **Media**: the cover turns like a record. Ten band equalizer for everything that plays; the music ripples along its line. |
| ![Network](assets/screenshots/network.webp) | ![Control](assets/screenshots/control.webp) |
| **Network**: Wi-Fi or Bluetooth as a hub with its details around it. Scan, connect, forget. | **Control**: volume, brightness and microphone. CPU and memory history drawn as a mountain range. |
| ![Power](assets/screenshots/power.webp) | ![Notifications](assets/screenshots/notifications.webp) |
| **Power**: battery, brightness, volume and the power profile. The current wallpaper opens the picker. Lock and suspend; hold to log out, restart or shut down. | **Notifications**: the shell is its own notification server. Toasts, swipe to dismiss, do not disturb, clear all. |
| ![Focus](assets/screenshots/focus.webp) | ![Wallpaper picker](assets/screenshots/wallpaper.webp) |
| **Focus**: hold to close every window and open a fixed set of apps, or look at the screen time. | **Wallpapers**: slanted cards to scroll through, filter by colour or type to search. The chosen one recolours the shell. |

## How it works

```
shell.qml        entry point: one bar per monitor, wallpaper picker, toasts, IPC
bar/             the bar and its items
panels/          everything that drops down from the bar
common/          building blocks: Theme, Drop (a panel let down from the bar), sliders, ...
services/        singletons that read the system: audio, network, battery, weather, ...
scripts/         helpers: wallpaper colours, audio spectrum, equalizer, focus mode
```

- **Services** talk to the system through Quickshell: PipeWire for audio, NetworkManager
  and BlueZ for the network panel, UPower for the battery, MPRIS for media, and `/proc`
  and `/sys` for CPU, memory, temperature and brightness.
- **Colours**: `scripts/wallpapers.py` makes thumbnails of the wallpapers and picks a
  palette from each one (shadows for the surfaces, the two strongest colours for the
  accents). `common/Theme.qml` uses the palette of the current wallpaper.
- **Equalizer**: a PipeWire filter chain (`scripts/equalizer.conf`) that only runs while a
  band is off zero, so "Flat" leaves the sound untouched.
- **Weather** comes from [Open-Meteo](https://open-meteo.com), which needs no API key. The
  place is the city of the system time zone until another one is chosen in the panel.
- **State** that survives restarts (screen time, equalizer, chosen city, stopwatch, do not
  disturb) is kept in `~/.local/state/quickshell`, outside this repository.

## Requirements

- [Quickshell](https://quickshell.org), a recent build (uses the Networking and Bluetooth modules)
- Hyprland with a **Lua config**: the dispatchers are written as `hl.dsp.*(...)`
- hyprpaper for the wallpaper (hyprlock is updated too, if present)
- PipeWire and WirePlumber (`pw-cli`, `pw-record`)
- NetworkManager, BlueZ, UPower, systemd-logind
- Python 3 with `numpy` and `pillow`
- `curl`, `jq`, `iproute2`, `notify-send`
- Fonts: URW Gothic, Ubuntu Sans, JetBrainsMono Nerd Font Propo
- Icon theme: Yaru-dark

## Installation

```sh
git clone https://github.com/darciarch/darciarch-quickshell-dotfiles ~/.config/quickshell
qs
```

Start `qs` from your compositor's autostart to have it on every login.

### Keybindings

The shell can be driven over IPC, so you can bind these to keys in Hyprland:

```sh
qs ipc call bar toggle                  # hide or show the bar on this workspace
qs ipc call panel toggle <name>         # time, usage, map, control, media, network,
                                        # power, wallpaper, notifications, focus, screentime
qs ipc call panel close
```

### Make it yours

| What | Where |
|---|---|
| Apps that focus mode opens | `scripts/focus.sh` |
| Wallpaper folder (`~/Pictures/Wallpapers`) | `services/Wallpapers.qml` |
| Fonts and fallback colours | `common/Theme.qml` |
| Workspace grid width (10 per row) | `services/Workspaces.qml` |
| Brightness key script (`~/.config/hypr/scripts/brightness.sh`) | `services/Brightness.qml` |

## Credits

- **[Serpantinum](https://serpantinum.dev)** by Illia Miroshnichenko
  ([source](https://github.com/ilyamiro/serpantinum), AGPL-3.0). This is not a fork; the
  code here was written from scratch, but the look and many ideas of several modules come
  from Serpantinum. If you like this, go and look at the original.
- [Quickshell](https://quickshell.org), which makes all of this possible.
- Weather data by [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0).
- Wallpapers from [wallhaven](https://wallhaven.cc); they are not part of this repository.

## License

[GNU Affero General Public License v3.0 or later](LICENSE).
