#!/usr/bin/env bash
# install.sh: installs what this Quickshell config needs and puts the config in
# ~/.config/quickshell. It knows Arch, Fedora, Debian, Ubuntu, openSUSE Tumbleweed and
# NixOS, and the distributions built on them. Run it as your own user; it asks for sudo
# when it installs packages. `./installation/install.sh --help` lists the options.
set -euo pipefail

REPO_URL="https://github.com/darciarch/darciarch-quickshell-dotfiles.git"
TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
HYPR_DIR="$HOME/.config/hypr"           # the QML reads hyprpaper.conf from here
WALLPAPERS="$HOME/Pictures/Wallpapers"  # fixed in services/Wallpapers.qml
FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"

MIN_QUICKSHELL=0.3.0  # the Networking and Bluetooth modules
MIN_HYPRLAND=0.55.0   # the Lua config: dispatchers are written as hl.dsp.*(...)

URW_URL="https://raw.githubusercontent.com/ArtifexSoftware/urw-base35-fonts/20200910/fonts"
UBUNTU_SANS_URL="https://github.com/canonical/Ubuntu-Sans-fonts/releases/download/v1.006/UbuntuSans-fonts-1.006.zip"
NERD_FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz"
QUICKSHELL_DOCS="https://quickshell.org/docs/v0.3.2/guide/install-setup/"

assume_yes=false
dry_run=false
link=false
do_packages=true
do_fonts=true
do_config=true

notes=()    # warnings, repeated at the end
autostart=false  # hyprland.lua does not start the shell yet
workdir=""  # temporary downloads
SUDO=""

usage() {
    cat <<EOF
Usage: ./installation/install.sh [options]

Installs Quickshell, Hyprland and everything this config uses with your
distribution's package manager, downloads the fonts your distribution does not
package, and puts the config in $TARGET.

Options:
  -y, --yes          do not ask, answer yes
  -n, --dry-run      show what would be done, change nothing
      --link         link $TARGET to this checkout instead of copying it
      --no-packages  do not install packages
      --no-fonts     do not download fonts
      --no-config    leave $TARGET alone
  -h, --help         show this help

Supported: Arch (and Manjaro, EndeavourOS, CachyOS, ...), Fedora, Debian 13 and
newer, Ubuntu 26.10 and newer (and Mint, Pop!_OS, ... on such a base), openSUSE
Tumbleweed and NixOS.
EOF
}

# --- output -------------------------------------------------------------------

if [[ -t 1 ]]; then
    bold=$'\e[1m' dim=$'\e[2m' red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' blue=$'\e[34m' reset=$'\e[0m'
else
    bold="" dim="" red="" green="" yellow="" blue="" reset=""
fi

step() { printf '\n%s==>%s %s%s%s\n' "$blue" "$reset" "$bold" "$*" "$reset"; }
info() { printf '    %s\n' "$*"; }
ok()   { printf '    %sok%s %s\n' "$green" "$reset" "$*"; }
warn() { printf '    %s!!%s %s\n' "$yellow" "$reset" "$*" >&2; notes+=("$*"); }
die()  { printf '%serror:%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }

# Prints a command, then runs it unless this is a dry run
run() {
    local shown
    printf -v shown '%q ' "$@"
    printf '    %s$ %s%s\n' "$dim" "${shown% }" "$reset"
    $dry_run || "$@"
}

as_root() { run $SUDO "$@"; }

# Writes the remaining arguments, one per line, to a file owned by root
write_root_file() {
    local path=$1
    shift
    printf '    %s$ (write %s)%s\n' "$dim" "$path" "$reset"
    $dry_run || printf '%s\n' "$@" | $SUDO tee "$path" >/dev/null
}

# Asks on the terminal, so it also works when the script itself comes from a pipe
ask() {
    $assume_yes && return 0
    local reply
    printf '%s [Y/n] ' "$1" 2>/dev/null >/dev/tty || die "No terminal to ask on. Run again with --yes."
    read -r reply </dev/tty || die "No terminal to ask on. Run again with --yes."
    [[ -z $reply || $reply == [Yy]* ]]
}

# --- versions -----------------------------------------------------------------

# The first dotted version number in a text: "Hyprland 0.56.2 built ..." -> 0.56.2
version_of() {
    if [[ $1 =~ [0-9]+(\.[0-9]+)+ ]]; then
        printf '%s\n' "${BASH_REMATCH[0]}"
    fi
}

# version_ge HAVE NEED: true when HAVE is NEED or newer
version_ge() {
    [[ -n $1 ]] && [[ $(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1) == "$2" ]]
}

has() { command -v "$1" >/dev/null 2>&1; }

quickshell_version() { if has qs; then version_of "$(qs --version 2>/dev/null)"; fi; }

# Hyprland may refuse to start at all where it cannot get its capabilities (a
# container), so fall back to the running instance and then to the package database
hyprland_version() {
    has Hyprland || return 0
    local version
    version=$(version_of "$(Hyprland --version 2>/dev/null || true)")
    [[ -n $version ]] || version=$(version_of "$(hyprctl version 2>/dev/null || true)")
    [[ -n $version ]] || version=$(version_of "$(package_version hyprland)")
    printf '%s\n' "$version"
}

package_version() {
    if has dpkg-query; then
        dpkg-query -W -f '${Version}' "$1" 2>/dev/null || true
    elif has pacman; then
        pacman -Q "$1" 2>/dev/null || true
    elif has rpm; then
        rpm -q --qf '%{VERSION}' "$1" 2>/dev/null || true
    fi
}

# --- what is this system --------------------------------------------------------

os_id="" os_like="" os_name="" os_codename="" family=unknown

detect_system() {
    if [[ -r /etc/os-release ]]; then
        { read -r os_id; read -r os_like; read -r os_name; read -r os_codename; } < <(
            # shellcheck source=/dev/null
            . /etc/os-release
            printf '%s\n' "${ID:-}" "${ID_LIKE:-}" "${PRETTY_NAME:-${NAME:-}}" "${VERSION_CODENAME:-}")
    fi
    os_name=${os_name:-unknown Linux}
    local like=" $os_like "

    case $os_id in
        nixos) family=nixos ;;
        arch | archarm | artix | endeavouros | manjaro | cachyos | garuda) family=arch ;;
        fedora | nobara | ultramarine) family=fedora ;;
        debian | ubuntu | linuxmint | pop | elementary | zorin | neon | kali | raspbian) family=debian ;;
        opensuse-tumbleweed | opensuse-slowroll) family=suse ;;
        opensuse-leap) family=unknown ;;  # no Hyprland there
        *)
            case $like in
                *" arch "*) family=arch ;;
                *" fedora "*) family=fedora ;;
                *" debian "* | *" ubuntu "*) family=debian ;;
            esac
            ;;
    esac

    # Image based Fedora (Silverblue, Kinoite, Bazzite, ...) has no dnf to install with
    if [[ $family == fedora && -e /run/ostree-booted ]]; then
        family=ostree
    fi
}

is_ubuntu_based() { [[ $os_id == ubuntu || " $os_like " == *" ubuntu "* ]]; }

# --- packages -----------------------------------------------------------------

want_quickshell=true
want_hyprland=true

# Quickshell, Hyprland and hyprpaper may already come from elsewhere (a -git package,
# a local build). Only the ones that are missing or too old are installed.
hypr_packages() {
    if $want_quickshell; then echo quickshell; fi
    if $want_hyprland; then echo hyprland; fi
    if ! has hyprpaper; then echo hyprpaper; fi
}

# hyprlock is optional: the wallpaper picker only writes the wallpaper into its
# config. It is installed on its own, so a broken package does not stop the rest.
install_hyprlock() {
    has hyprlock && return 0
    as_root "$@" hyprlock || warn "hyprlock could not be installed. It is optional: it only gets the wallpaper for the lock screen"
}

install_arch() {
    local packages=(pipewire pipewire-audio wireplumber networkmanager bluez upower
                    python python-numpy python-pillow curl jq iproute2 libnotify git
                    fontconfig tar xz gsfonts ttf-jetbrains-mono-nerd)
    # Arch wants the system upgraded together with anything new
    as_root pacman -Syu --needed --noconfirm "${packages[@]}" \
        || die "pacman could not install the packages; see the messages above"

    # Quickshell is in [extra] on Arch, but not yet in every Arch based distribution
    local repo=() aur=(yaru-icon-theme) name
    for name in $(hypr_packages); do
        if pacman -Si "$name" >/dev/null 2>&1; then repo+=("$name"); else aur+=("$name"); fi
    done
    if ((${#repo[@]})); then
        as_root pacman -S --needed --noconfirm "${repo[@]}" \
            || die "pacman could not install ${repo[*]}; see the messages above"
    fi
    aur_install "${aur[@]}"
    install_hyprlock pacman -S --needed --noconfirm
}

# Builds AUR packages with paru or yay, or with makepkg when there is neither
aur_install() {
    local missing=() name
    for name in "$@"; do
        pacman -Qq "$name" >/dev/null 2>&1 || missing+=("$name")
    done
    ((${#missing[@]})) || return 0

    local helper
    for helper in paru yay; do
        if has "$helper"; then
            run "$helper" -S --needed --noconfirm "${missing[@]}" \
                || warn "$helper could not install ${missing[*]} from the AUR"
            return 0
        fi
    done

    as_root pacman -S --needed --noconfirm base-devel git
    local base dir files
    for name in "${missing[@]}"; do
        base=$(curl -fsS "https://aur.archlinux.org/rpc/v5/info?arg[]=$name" | jq -r '.results[0].PackageBase // empty') || base=""
        if [[ -z $base ]]; then
            warn "$name was not found in the AUR"
            continue
        fi
        dir="$workdir/aur/$base"
        run git clone --depth 1 "https://aur.archlinux.org/$base.git" "$dir"
        if $dry_run; then
            info "(would build $base with makepkg and install $name)"
            continue
        fi
        if ! (cd "$dir" && run makepkg --syncdeps --noconfirm --needed); then
            warn "$name could not be built from the AUR"
            continue
        fi
        # A split package builds several packages; install only the one asked for
        mapfile -t files < <(cd "$dir" && makepkg --packagelist | grep -E "/$name-[^-/]+-[^-/]+-[^-/]+\.pkg\.tar\.[a-z0-9]+$")
        if ((${#files[@]})); then
            as_root pacman -U --needed --noconfirm "${files[@]}" || warn "$name could not be installed"
        else
            warn "Building $name from the AUR gave no package"
        fi
    done
}

install_fedora() {
    local packages=(pipewire pipewire-utils wireplumber NetworkManager bluez upower
                    python3 python3-numpy python3-pillow curl jq iproute libnotify git
                    fontconfig tar xz urw-base35-gothic-fonts yaru-icon-theme)
    local hypr
    mapfile -t hypr < <(hypr_packages)
    if ((${#hypr[@]})) || ! has hyprlock; then
        dnf copr --help >/dev/null 2>&1 || as_root dnf install -y 'dnf-command(copr)'
        # Fedora's own Quickshell is older than 0.3, and it has none of the Hypr tools
        if $want_quickshell; then
            as_root dnf copr enable -y errornointernet/quickshell
        fi
        if [[ " ${hypr[*]} " == *" hypr"* ]] || ! has hyprlock; then
            as_root dnf copr enable -y sdegler/hyprland
        fi
    fi
    as_root dnf install -y --skip-unavailable "${packages[@]}" "${hypr[@]}" \
        || die "dnf could not install the packages; see the messages above"
    install_hyprlock dnf install -y
}

# The version apt would install, empty if it has none
apt_candidate() {
    apt-cache policy "$@" 2>/dev/null | sed -n 's/^ *Candidate: //p' | grep -v '^(none)$' || true
}

install_debian() {
    as_root apt-get update

    # Debian 13 has Quickshell and a new enough Hyprland only in its backports
    local target_release=""
    if [[ $os_id == debian && -n $os_codename ]] && $want_quickshell \
        && ! version_ge "$(version_of "$(apt_candidate quickshell)")" "$MIN_QUICKSHELL"; then
        local backports="$os_codename-backports"
        if grep -q " $backports/" < <(apt-cache policy); then
            target_release=$backports
        elif ask "    Quickshell for Debian $os_codename is in $backports. Enable $backports?"; then
            write_root_file "/etc/apt/sources.list.d/$backports.sources" \
                "Types: deb" \
                "URIs: http://deb.debian.org/debian" \
                "Suites: $backports" \
                "Components: main" \
                "Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg"
            as_root apt-get update
            target_release=$backports
        fi
    fi

    local wanted=(pipewire pipewire-bin wireplumber network-manager bluez upower
                  python3 python3-numpy python3-pil curl jq iproute2 libnotify-bin git
                  fontconfig tar xz-utils fonts-urw-base35 fonts-ubuntu-sans yaru-theme-icon
                  qml6-module-qtquick-shapes qt6-wayland)
    # On Ubuntu, Ubuntu Sans comes with fonts-ubuntu
    if is_ubuntu_based; then wanted+=(fonts-ubuntu); fi

    local packages=() missing=() name
    for name in "${wanted[@]}"; do
        if [[ -n $(apt_candidate "$name") ]]; then
            packages+=("$name")
        elif [[ $name != fonts-ubuntu-sans ]]; then  # downloaded below when missing
            missing+=("$name")
        fi
    done
    ((${#missing[@]} == 0)) || warn "Not in your package sources: ${missing[*]}"

    local hypr=() release_args=() candidate
    [[ -z $target_release ]] || release_args=(-t "$target_release")
    for name in $(hypr_packages); do
        candidate=$(version_of "$(apt_candidate "${release_args[@]}" "$name")")
        case $name in
            quickshell)
                if version_ge "$candidate" "$MIN_QUICKSHELL"; then
                    hypr+=("$name")
                else
                    local hint=""
                    if is_ubuntu_based && ! grep -q '/universe ' < <(apt-cache policy); then
                        hint=" On Ubuntu it is in the universe component, which is off here: sudo add-apt-repository universe"
                    fi
                    warn "Quickshell $MIN_QUICKSHELL or newer is not in the package sources of $os_name (${candidate:-none there}). It is in Debian 13 (backports) and newer and in Ubuntu 26.10 and newer; or build it: $QUICKSHELL_DOCS.$hint"
                fi
                ;;
            hyprland)
                if version_ge "$candidate" "$MIN_HYPRLAND"; then
                    hypr+=("$name")
                else
                    warn "Hyprland $MIN_HYPRLAND or newer is not in the package sources of $os_name (${candidate:-none there})"
                fi
                ;;
            *)
                if [[ -n $candidate ]]; then hypr+=("$name"); else warn "$name is not in your package sources"; fi
                ;;
        esac
    done

    as_root apt-get install -y "${packages[@]}" \
        || die "apt-get could not install the packages; see the messages above"
    if ((${#hypr[@]})); then
        as_root apt-get install -y "${release_args[@]}" "${hypr[@]}" \
            || die "apt-get could not install ${hypr[*]}; see the messages above"
    fi
    install_hyprlock apt-get install -y "${release_args[@]}"
}

install_suse() {
    local packages=(pipewire pipewire-tools wireplumber NetworkManager bluez upower
                    python3 python3-numpy python3-Pillow curl jq iproute2 libnotify-tools git
                    fontconfig tar xz urw-base35-fonts yaru-icon-theme
                    qt6-declarative-imports qt6-wayland)
    local hypr=() name
    for name in $(hypr_packages); do
        [[ $name == quickshell ]] || hypr+=("$name")
    done
    as_root zypper --non-interactive install "${packages[@]}" "${hypr[@]}" \
        || die "zypper could not install the packages; see the messages above"
    install_hyprlock zypper --non-interactive install

    # Quickshell is only in community projects on the openSUSE Build Service
    if $want_quickshell; then
        info "Quickshell is not in the openSUSE repositories. opi lists the builds on"
        info "the openSUSE Build Service: pick one with version $MIN_QUICKSHELL or newer."
        has opi || as_root zypper --non-interactive install opi
        run opi quickshell </dev/tty || warn "Quickshell was not installed from OBS"
    fi
}

install_nixos() {
    info "NixOS installs packages and services from your system configuration, so this"
    info "script changes nothing there. Add the module that comes with this config:"
    info ""
    info "    imports = [ $TARGET/installation/nix/module.nix ];"
    info ""
    info "to /etc/nixos/configuration.nix and run: sudo nixos-rebuild switch"
    info "(With a flake, copy installation/nix/module.nix into your flake and import it from there.)"
    if ! version_ge "$(quickshell_version)" "$MIN_QUICKSHELL" || ! version_ge "$(hyprland_version)" "$MIN_HYPRLAND"; then
        notes+=("NixOS: import $TARGET/installation/nix/module.nix in configuration.nix, then run sudo nixos-rebuild switch")
    fi
}

install_ostree() {
    warn "Image based Fedora is not handled here. Add the COPR repositories errornointernet/quickshell and sdegler/hyprland, then layer the packages with rpm-ostree install (see the README)"
}

install_unknown() {
    warn "This script does not know how to install packages on $os_name. Install them by hand (see Requirements in the README): Quickshell $MIN_QUICKSHELL+, Hyprland $MIN_HYPRLAND+, hyprpaper, hyprlock, PipeWire and WirePlumber, NetworkManager, BlueZ, UPower, Python 3 with numpy and pillow, curl, jq, iproute2, notify-send, the Yaru icon theme"
}

install_packages() {
    step "Installing packages"
    "install_$family"
}

# --- fonts --------------------------------------------------------------------

has_font() { [[ -n $(fc-list "$1" family 2>/dev/null) ]]; }

fetch() { run curl -fL --retry 2 --progress-bar -o "$2" "$1"; }

# Each of these returns non-zero as soon as a step fails (set -e is off inside an if)
font_jetbrains() {
    local dest="$FONT_DIR/JetBrainsMonoNerd"
    fetch "$NERD_FONT_URL" "$workdir/JetBrainsMono.tar.xz" || return
    run mkdir -p "$dest" || return
    run tar -xJf "$workdir/JetBrainsMono.tar.xz" -C "$dest" --wildcards 'JetBrainsMonoNerdFontPropo-*.ttf'
}

font_ubuntu_sans() {
    local dest="$FONT_DIR/UbuntuSans"
    # Only the two variable fonts, which hold every weight and width
    local extract='import pathlib, sys, zipfile
archive = zipfile.ZipFile(sys.argv[1])
for name in archive.namelist():
    if "/variable/" in name and name.endswith(".ttf") and not name.startswith("__MACOSX"):
        (pathlib.Path(sys.argv[2]) / pathlib.PurePosixPath(name).name).write_bytes(archive.read(name))'
    has python3 || return
    fetch "$UBUNTU_SANS_URL" "$workdir/UbuntuSans.zip" || return
    run mkdir -p "$dest" || return
    printf '    %s$ (unpack the variable fonts to %s)%s\n' "$dim" "$dest" "$reset"
    $dry_run || python3 -I -c "$extract" "$workdir/UbuntuSans.zip" "$dest"
}

font_urw_gothic() {
    local dest="$FONT_DIR/URWGothic" name
    for name in URWGothic-Book URWGothic-BookOblique URWGothic-Demi URWGothic-DemiOblique; do
        fetch "$URW_URL/$name.otf" "$workdir/$name.otf" || return
    done
    run mkdir -p "$dest" || return
    run cp "$workdir"/URWGothic-*.otf "$dest/"
}

install_fonts() {
    step "Fonts"
    if [[ $family == nixos ]]; then
        info "On NixOS the fonts come from installation/nix/module.nix."
        return
    fi
    if ! has fc-list; then
        warn "fontconfig (fc-list) is missing, so the fonts could not be checked"
        return
    fi

    local changed=false font
    for font in "URW Gothic:font_urw_gothic" "Ubuntu Sans:font_ubuntu_sans" "JetBrainsMono NFP:font_jetbrains"; do
        if has_font "${font%%:*}"; then
            ok "${font%%:*}"
        else
            info "Downloading ${font%%:*} to $FONT_DIR"
            if "${font#*:}"; then
                changed=true
            else
                warn "${font%%:*} could not be downloaded"
            fi
        fi
    done
    if $changed; then
        run fc-cache -f "$FONT_DIR"
    fi
}

# --- the config itself -----------------------------------------------------------

source_dir=""     # this checkout, when the script runs from one
config_action=""  # here, update, copy, link or clone

# The checkout this script is in (the folder above installation/). Empty when the
# script comes from a pipe (curl ... | bash).
find_checkout() {
    local script=${BASH_SOURCE[0]:-}
    [[ -n $script && -f $script ]] || return 0
    local dir
    dir=$(cd "$(dirname "$script")/.." && pwd -P)
    if [[ -f $dir/shell.qml && -d $dir/services ]]; then
        printf '%s\n' "$dir"
    fi
}

is_this_repo() {
    [[ -d $1/.git ]] && [[ $(git -C "$1" remote get-url origin 2>/dev/null) == *darciarch-quickshell-dotfiles* ]]
}

plan_config() {
    source_dir=$(find_checkout)
    if [[ -n $source_dir && $source_dir == "$(realpath -m "$TARGET")" ]]; then
        config_action=here
    elif [[ -z $source_dir ]] && is_this_repo "$TARGET"; then
        config_action=update
    elif [[ -n $source_dir ]]; then
        if $link; then config_action="link"; else config_action="copy"; fi
    else
        config_action=clone
    fi
}

describe_config() {
    case $config_action in
        here) echo "use the config where it is, in $TARGET" ;;
        update) echo "update $TARGET with git pull" ;;
        copy) echo "copy this checkout to $TARGET" ;;
        link) echo "link $TARGET to this checkout" ;;
        clone) echo "clone $REPO_URL to $TARGET" ;;
    esac
}

install_config() {
    step "Config"
    case $config_action in
        here)
            ok "The config is already in $TARGET"
            return
            ;;
        update)
            run git -C "$TARGET" pull --ff-only || warn "$TARGET could not be updated (local changes?); it was left as it is"
            return
            ;;
    esac

    if [[ -e $TARGET || -L $TARGET ]]; then
        local backup
        backup="$TARGET.bak-$(date +%Y%m%d-%H%M%S)"
        run mv "$TARGET" "$backup"
        info "Your previous config is now in $backup"
    fi
    run mkdir -p "$(dirname "$TARGET")"
    case $config_action in
        copy) run cp -a "$source_dir" "$TARGET" ;;
        link) run ln -s "$source_dir" "$TARGET" ;;
        clone) run git clone "$REPO_URL" "$TARGET" ;;
    esac
}

# --- desktop setup ------------------------------------------------------------

setup_desktop() {
    step "Wallpapers and Hyprland"
    if [[ -d $WALLPAPERS ]]; then
        ok "$WALLPAPERS"
    else
        run mkdir -p "$WALLPAPERS"
    fi

    # The wallpaper picker remembers the choice in hyprpaper.conf and reads it back
    # from there, so it needs a file with a path line
    if [[ -f $HYPR_DIR/hyprpaper.conf ]]; then
        ok "$HYPR_DIR/hyprpaper.conf"
    else
        local images
        shopt -s nullglob nocaseglob
        images=("$WALLPAPERS"/*.{png,jpg,jpeg,webp,bmp})
        shopt -u nullglob nocaseglob
        if ((${#images[@]})); then
            info "Writing $HYPR_DIR/hyprpaper.conf with ${images[0]##*/}"
            run mkdir -p "$HYPR_DIR"
            if ! $dry_run; then
                printf 'splash = false\nwallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "${images[0]}" >"$HYPR_DIR/hyprpaper.conf"
            fi
        else
            warn "Put pictures in $WALLPAPERS and write $HYPR_DIR/hyprpaper.conf (see the README); the wallpaper picker keeps its choice there"
        fi
    fi

    if [[ -f $HYPR_DIR/hyprland.lua ]]; then
        ok "$HYPR_DIR/hyprland.lua"
        # Any mention of qs or quickshell that is not only "qs ipc ..." in a keybinding
        if ! grep -vqE '(qs|quickshell) +(ipc|kill|log)' \
            < <(grep -E '(^|[^[:alnum:]_.-])(qs|quickshell)([^[:alnum:]_.-]|$)' "$HYPR_DIR/hyprland.lua"); then
            autostart=true
            info "hyprland.lua does not start qs yet (see the end)"
        fi
    else
        autostart=true
        warn "$HYPR_DIR/hyprland.lua is missing. The shell sends Hyprland commands in the Lua form, which needs Hyprland $MIN_HYPRLAND or newer with a Lua config"
    fi
}

setup_services() {
    [[ $family != nixos ]] || return 0
    if [[ ! -d /run/systemd/system ]]; then
        info "systemd is not running here; services were not checked"
        return
    fi
    step "Services"
    if systemctl cat bluetooth.service >/dev/null 2>&1; then
        if systemctl is-enabled --quiet bluetooth.service 2>/dev/null; then
            ok "Bluetooth"
        else
            as_root systemctl enable --now bluetooth.service || warn "The Bluetooth service could not be turned on"
        fi
    fi
    if systemctl is-active --quiet NetworkManager.service 2>/dev/null; then
        ok "NetworkManager"
    else
        # Not switched on here: it takes over from whatever manages the network now
        warn "NetworkManager is not running, and the network panel needs it. Turn it on with: sudo systemctl enable --now NetworkManager (it replaces systemd-networkd, iwd or netctl if you use one)"
    fi
}

# --- final check --------------------------------------------------------------

has_icon_theme() {
    local dirs dir
    IFS=: read -ra dirs <<<"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
    for dir in "${XDG_DATA_HOME:-$HOME/.local/share}" "${dirs[@]}"; do
        [[ -f $dir/icons/$1/index.theme ]] && return 0
    done
    [[ -f $HOME/.icons/$1/index.theme ]]
}

check_all() {
    step "Check"
    local version
    version=$(quickshell_version)
    if version_ge "$version" "$MIN_QUICKSHELL"; then ok "Quickshell $version"; else warn "Quickshell $MIN_QUICKSHELL or newer is needed (found: ${version:-none})"; fi
    version=$(hyprland_version)
    if version_ge "$version" "$MIN_HYPRLAND"; then ok "Hyprland $version"; else warn "Hyprland $MIN_HYPRLAND or newer is needed (found: ${version:-none})"; fi

    local missing=() command
    for command in hyprpaper pw-cli pw-record pipewire python3 curl jq ip notify-send busctl; do
        has "$command" || missing+=("$command")
    done
    if ((${#missing[@]})); then warn "Commands not found: ${missing[*]}"; else ok "Commands"; fi

    if has python3 && python3 -I -c 'import numpy, PIL' 2>/dev/null; then
        ok "Python with numpy and pillow"
    else
        warn "Python 3 with numpy and pillow is needed for the wallpaper colours and the spectrum"
    fi

    if has_icon_theme Yaru-dark; then ok "Yaru-dark icons"; else warn "The Yaru-dark icon theme is missing; icons in the shell will be blank"; fi

    if has fc-list; then
        local font
        for font in "URW Gothic" "Ubuntu Sans" "JetBrainsMono NFP"; do
            has_font "$font" || warn "Font missing: $font"
        done
    fi
}

summary() {
    step "Done"
    if $dry_run; then
        info "This was a dry run; nothing was changed."
    fi
    if ((${#notes[@]})); then
        printf '\n    %sLook at these:%s\n' "$yellow" "$reset"
        local note
        for note in "${notes[@]}"; do
            printf '    - %s\n' "$note"
        done
    fi
    printf '\n    Start the shell:  qs -d    (restart it: qs kill && qs -d)\n'
    if $autostart; then
        cat <<EOF
    To start it with Hyprland, put this in $HYPR_DIR/hyprland.lua:

        hl.on("hyprland.start", function ()
            hl.exec_cmd("qs")
        end)
EOF
    fi
    printf '    Wallpapers go in %s. The keybindings are in the README.\n' "$WALLPAPERS"
}

# --- main ---------------------------------------------------------------------

main() {
    while (($#)); do
        case $1 in
            -y | --yes) assume_yes=true ;;
            -n | --dry-run) dry_run=true ;;
            --link) link=true ;;
            --no-packages) do_packages=false ;;
            --no-fonts) do_fonts=false ;;
            --no-config) do_config=false ;;
            -h | --help) usage; exit 0 ;;
            *) usage >&2; die "Unknown option: $1" ;;
        esac
        shift
    done

    ((EUID != 0)) || die "Run this as your own user, not as root. It asks for sudo when it needs it."
    detect_system
    plan_config

    version_ge "$(quickshell_version)" "$MIN_QUICKSHELL" && want_quickshell=false
    version_ge "$(hyprland_version)" "$MIN_HYPRLAND" && want_hyprland=false

    if has sudo; then
        SUDO=sudo
    elif has doas; then
        SUDO=doas
    elif $do_packages && [[ $family =~ ^(arch|fedora|debian|suse)$ ]] && ! $dry_run; then
        die "Neither sudo nor doas was found, so packages cannot be installed. Run with --no-packages to skip them."
    else
        SUDO=sudo
    fi

    printf '%sQuickshell dotfiles installer%s\n' "$bold" "$reset"
    info "System: $os_name ($family)"
    info "This will:"
    if $do_packages; then
        case $family in
            arch) info "- upgrade the system and install the packages with pacman, and yaru-icon-theme from the AUR" ;;
            fedora) info "- install the packages with dnf, Quickshell and Hyprland from COPR (errornointernet/quickshell, sdegler/hyprland)" ;;
            debian) info "- install the packages with apt" ;;
            suse) info "- install the packages with zypper, and Quickshell from the openSUSE Build Service with opi" ;;
            nixos) info "- show what to add to your NixOS configuration (nothing is installed)" ;;
            *) info "- list the packages to install by hand (this system is not known to the script)" ;;
        esac
        if [[ $family != nixos ]]; then info "- turn on the Bluetooth service if it is off"; fi
    fi
    if $do_fonts && [[ $family != nixos ]]; then info "- download the fonts that are missing to $FONT_DIR"; fi
    if $do_config; then
        info "- $(describe_config)"
        if [[ $config_action =~ ^(copy|link|clone)$ ]] && [[ -e $TARGET || -L $TARGET ]]; then
            info "  (the config there now is moved to $TARGET.bak-<date>)"
        fi
    fi
    info "- create $WALLPAPERS"
    $dry_run && info "(dry run: commands are shown, not run)"
    echo
    ask "Continue?" || die "Stopped; nothing was changed."

    workdir=$(mktemp -d)
    trap 'rm -rf "$workdir"' EXIT

    if $do_packages; then install_packages; fi
    if $do_fonts; then install_fonts; fi
    if $do_config; then install_config; fi
    setup_desktop
    if $do_packages; then setup_services; fi
    check_all
    summary
}

main "$@"
