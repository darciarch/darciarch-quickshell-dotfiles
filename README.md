<div align="center">

# Quickshell dotfiles

<img src="assets/video/preview.webp" alt="A 30 second tour of the shell" width="100%">

A desktop shell for [Hyprland](https://hyprland.org), written in QML with
[Quickshell](https://quickshell.org).<br>
One thin bar at the top; everything else drops down from it as a panel.<br>
The colours of the whole shell are taken from the wallpaper.

[![Hyprland 0.55+](https://img.shields.io/badge/Hyprland-0.55%2B-4fd6ff?style=for-the-badge&logo=hyprland&logoColor=4fd6ff&labelColor=0b0629)](https://hyprland.org)
[![Quickshell 0.3+](https://img.shields.io/badge/Quickshell-0.3%2B-b9a8ff?style=for-the-badge&logo=qt&logoColor=b9a8ff&labelColor=0b0629)](https://quickshell.org)
[![License AGPL-3.0](https://img.shields.io/badge/License-AGPL--3.0-ff5470?style=for-the-badge&labelColor=0b0629)](LICENSE)

<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/archlinux/1793D1" width="28" alt="Arch Linux" title="Arch Linux"></a>&nbsp;&nbsp;&nbsp;
<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/fedora/51A2DA" width="28" alt="Fedora" title="Fedora"></a>&nbsp;&nbsp;&nbsp;
<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/debian/A81D33" width="28" alt="Debian" title="Debian"></a>&nbsp;&nbsp;&nbsp;
<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/ubuntu/E95420" width="28" alt="Ubuntu" title="Ubuntu"></a>&nbsp;&nbsp;&nbsp;
<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/opensuse/73BA25" width="28" alt="openSUSE" title="openSUSE"></a>&nbsp;&nbsp;&nbsp;
<a href="#supported-distributions"><img src="https://cdn.simpleicons.org/nixos/5277C3" width="28" alt="NixOS" title="NixOS"></a>

</div>

> Design inspired by [Serpantinum](https://serpantinum.dev) by Illia Miroshnichenko.
> See [Credits](#credits).

## The bar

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

![Time and weather panel](assets/screenshots/hero.webp)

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
installation/    install.sh for Arch, Fedora, Debian, Ubuntu, openSUSE and NixOS, and
                 nix/module.nix, the NixOS module with the packages, services and fonts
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

## Supported distributions

The install script finds out which distribution it runs on and installs everything with
that distribution's own package manager.

| | Distribution | Versions | Setup |
|:-:|---|---|---|
| <img src="https://cdn.simpleicons.org/archlinux/1793D1" width="22" alt=""> | **Arch Linux**<br><sub>Manjaro, EndeavourOS, CachyOS, Garuda, Artix, Arch Linux ARM</sub> | rolling | ✅ automatic |
| <img src="https://cdn.simpleicons.org/fedora/51A2DA" width="22" alt=""> | **Fedora**<br><sub>Nobara, Ultramarine</sub> | current releases | ✅ automatic |
| <img src="https://cdn.simpleicons.org/debian/A81D33" width="22" alt=""> | **Debian** | 13 trixie (from backports), testing, unstable | ✅ automatic |
| <img src="https://cdn.simpleicons.org/ubuntu/E95420" width="22" alt=""> | **Ubuntu**<br><sub>and distributions built on it</sub> | 26.10 and newer | ✅ automatic |
| <img src="https://cdn.simpleicons.org/opensuse/73BA25" width="22" alt=""> | **openSUSE**<br><sub>Tumbleweed, Slowroll</sub> | rolling | ✅ automatic |
| <img src="https://cdn.simpleicons.org/nixos/5277C3" width="22" alt=""> | **NixOS** | | ❄️ [NixOS module](installation/nix/module.nix) |

On every distribution the shell needs Hyprland 0.55 or newer with a Lua config, and
Quickshell 0.3.0 or newer. Where each package comes from is listed under
[What it installs where](#what-it-installs-where).

> [!NOTE]
> **Not covered**: Ubuntu 26.04 LTS and older (no Quickshell, and Hyprland is older than
> 0.55), Debian 12, openSUSE Leap, and image based Fedora (Silverblue, Kinoite, Bazzite).
> There, install the [requirements](#requirements) by hand or
> [build Quickshell](https://quickshell.org/docs/v0.3.2/guide/install-setup/), then run
> `./installation/install.sh --no-packages` for the fonts and the config.

## Installation

The install script finds out which distribution it runs on, installs Quickshell,
Hyprland and everything else with that distribution's package manager, downloads the
fonts it does not package, and puts the config in `~/.config/quickshell`.

```sh
git clone https://github.com/darciarch/darciarch-quickshell-dotfiles
cd darciarch-quickshell-dotfiles
./installation/install.sh
```

Or without cloning first (the script clones the repository itself):

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/darciarch/darciarch-quickshell-dotfiles/master/installation/install.sh)
```

Run it as your own user, not as root; it asks for `sudo` when it installs packages.
Before it changes anything, it shows what it will do and asks. An existing
`~/.config/quickshell` is moved to `~/.config/quickshell.bak-<date>`, never deleted.
Run the script again to update: it pulls the latest version with `git pull`.

| Option | What it does |
|---|---|
| `-n`, `--dry-run` | Show the commands, change nothing |
| `-y`, `--yes` | Do not ask |
| `--link` | Link `~/.config/quickshell` to the clone instead of copying it |
| `--no-packages`, `--no-fonts`, `--no-config` | Skip that part |

### What it installs where

| Distribution | Quickshell | Hyprland, hyprpaper, hyprlock | Everything else |
|---|---|---|---|
| Arch, Manjaro, EndeavourOS, CachyOS, ... | `[extra]` (the AUR where a distribution does not have it yet) | `[extra]` | pacman, and `yaru-icon-theme` from the AUR (with paru or yay, or makepkg) |
| Fedora | COPR [errornointernet/quickshell](https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell/) | COPR [sdegler/hyprland](https://copr.fedorainfracloud.org/coprs/sdegler/hyprland/) | dnf |
| Debian 13 | `trixie-backports` (the script asks before it adds it) | `trixie-backports` | apt |
| Debian testing and unstable, Ubuntu 26.10 and newer, and distributions on them | apt | apt | apt |
| openSUSE Tumbleweed | the openSUSE Build Service with `opi`: pick a build with version 0.3.0 or newer | zypper | zypper |
| NixOS | [`installation/nix/module.nix`](installation/nix/module.nix), see below | | |

Fonts that the distribution has no package for (Ubuntu Sans, JetBrainsMono Nerd Font)
are downloaded to `~/.local/share/fonts`. Arch is upgraded with `pacman -Syu` along the
way, because Arch only supports new packages on an up to date system. The Bluetooth
service is turned on if it is off. NetworkManager is not: it would take over from
whatever manages your network now, so the script only says so when it is not running.

The script ends with a check of everything the shell needs, and lists what is still
missing.

### NixOS

On NixOS the script changes nothing in the system. It copies the config and tells you to
import [`installation/nix/module.nix`](installation/nix/module.nix), which turns on Hyprland, PipeWire,
NetworkManager, Bluetooth and UPower and installs the packages and fonts:

```nix
# /etc/nixos/configuration.nix
imports = [ /home/<you>/.config/quickshell/installation/nix/module.nix ];
```

Then run `sudo nixos-rebuild switch`. With a flake, copy the file into your flake and
import it from there. NetworkManager cannot run together with `networking.wireless`;
turn that off if you use it.

### Requirements

What the script installs, for doing it by hand:

- [Quickshell](https://quickshell.org) 0.3.0 or newer (it uses the Networking and
  Bluetooth modules)
- Hyprland 0.55 or newer with a **Lua config**: the dispatchers are written as
  `hl.dsp.*(...)`
- hyprpaper for the wallpaper; hyprlock is optional (the picker sets its wallpaper too)
- PipeWire and WirePlumber, with `pw-cli` and `pw-record`
- NetworkManager, BlueZ, UPower, systemd-logind
- Python 3 with `numpy` and `pillow`
- `curl`, `jq`, `iproute2`, `notify-send`
- Fonts: URW Gothic, Ubuntu Sans, JetBrainsMono Nerd Font Propo
- Icon theme: Yaru-dark
- On Debian and Ubuntu also `qml6-module-qtquick-shapes` and `qt6-wayland`

Then clone the repository to `~/.config/quickshell`:

```sh
git clone https://github.com/darciarch/darciarch-quickshell-dotfiles ~/.config/quickshell
```

### Hyprland setup

The script does not change your Hyprland config. Add these to
`~/.config/hypr/hyprland.lua`:

```lua
-- Start the shell with Hyprland
hl.on("hyprland.start", function ()
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("qs")
end)

-- Blur behind the bar and the notifications
for _, ns in ipairs({ "quickshell-bar", "quickshell-notifications" }) do
    hl.layer_rule({ name = "glass-" .. ns, match = { namespace = "^" .. ns .. "$" }, blur = true, ignore_alpha = 0.1 })
end

-- Brightness keys, with the same steps as scrolling on the bar
local qs_scripts = os.getenv("HOME") .. "/.config/quickshell/scripts/"
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(qs_scripts .. "brightness.sh up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(qs_scripts .. "brightness.sh down"), { locked = true, repeating = true })
```

`scripts/brightness.sh` changes the brightness through logind, so it needs neither root
nor the `video` group.

Put your wallpapers in `~/Pictures/Wallpapers`. The wallpaper picker keeps its choice in
`~/.config/hypr/hyprpaper.conf`, so that file needs a `path` line. If it is missing and
there is a picture in the folder, the script writes one; otherwise start from this:

```ini
splash = false
wallpaper {
    monitor =
    path = /home/<you>/Pictures/Wallpapers/<picture>.png
    fit_mode = cover
}
```

To start the shell by hand: `qs -d`. To restart it: `qs kill && qs -d`.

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
| Brightness steps (5 % on a perceptual curve) | `scripts/brightness.sh` |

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
