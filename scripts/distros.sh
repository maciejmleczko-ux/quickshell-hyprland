# shellcheck shell=bash
# Variables set here are read by the scripts that source this file.
# shellcheck disable=SC2034
# Distribution detection and per-distribution package data for install.sh / scripts/tui.sh
# / bootstrap.sh. Source this file (after scripts/common.sh), do not run it.
#
# ─── Sources (checked 2026-12-20) ────────────────────────────────────────────────────────
#  Quickshell
#   • Install guide (AUR / Fedora COPR / Guix / Nix):
#       https://quickshell.org/docs/master/guide/install-setup
#   • Build dependencies, Qt >= 6.6, cmake feature flags:
#       https://raw.githubusercontent.com/quickshell-mirror/quickshell/master/BUILD.md
#   • Arch: quickshell 0.3.2-1 in [extra] (deps incl. cpptrace, jemalloc, qt6-svg, qt6-wayland):
#       https://archlinux.org/packages/extra/x86_64/quickshell/
#   • Debian: 0.3.2-1 in testing/unstable, 0.3.0-1~bpo13+1 in trixie-backports:
#       https://tracker.debian.org/pkg/quickshell
#   • Fedora: official package is only 0.2.1 (git snapshot) in F44/F45/rawhide, so we prefer the
#     COPR named in the Quickshell guide (errornointernet/quickshell):
#       https://packages.fedoraproject.org/pkgs/quickshell/quickshell/
#       https://copr.fedorainfracloud.org/coprs/errornointernet/quickshell/
#   • Gentoo: gui-apps/quickshell 0.3.1/0.3.2/9999 in the GURU overlay (~amd64 ~arm64):
#       https://gpo.zugaina.org/gui-apps/quickshell
#   • openSUSE / Void: no official package confirmed – install.sh checks the repository at run
#     time and builds from source when there is none (home: OBS projects exist, e.g.
#     https://build.opensuse.org/package/show/home:Fisiu:apps/quickshell – not used).
#  Hyprland (wiki, hyprwm/hyprland-wiki content/getting-started/installation.md, 2026-12-19):
#       https://wiki.hypr.land/getting-started/Installation/
#   • Arch: `pacman -S hyprland` ([extra]).       • openSUSE Tumbleweed: `zypper in hyprland`
#     (in Factory; not available for Leap).       • Debian 14 (forky): `apt install hyprland`,
#     Debian 13: `apt install -t trixie-backports hyprland` (0.55.2, tracker.debian.org/pkg/hyprland).
#   • Fedora: not in the official repos since F43 (package retired) – wiki recommends the
#     COPR lionheartp/Hyprland:
#       https://discussion.fedoraproject.org/t/hyprland-package-seems-to-be-missing-from-fedora-43-repositories/172183
#   • Void: not in the official repos (packaging policy), third-party repo only:
#       https://github.com/Event-Horizon-VL/blackhole-vl
#   • Gentoo: hyproverlay (`eselect repository enable hyproverlay`, gui-wm/hyprland).
#   • NixOS: nixpkgs `hyprland` / `programs.hyprland.enable`, Quickshell: nixpkgs `quickshell`.
#   • Ubuntu: hyprland in universe (26.04: 0.53, 26.10: 0.56.2).
#  Package names marked "optional" below were not verified on a live system of that
#  distribution: install.sh skips an optional package the repository does not have.
# ──────────────────────────────────────────────────────────────────────────────────────────

# Project name for new user-facing strings (a later rename touches only this line).
HS_NAME="${HS_NAME:-luashell}"

# Quickshell from a distribution package must be at least this version; older packages are
# skipped in favour of COPR / a source build (the shell is developed against 0.3.x).
QS_PKG_MIN="0.3.0"
QS_COPR="errornointernet/quickshell"
HYPR_COPR="lionheartp/Hyprland"

DISTRO_ID=unknown DISTRO_LIKE="" DISTRO_VERSION="" DISTRO_CODENAME="" DISTRO_NAME=unknown
DISTRO_UBUNTU_CODENAME="" DISTRO_DEBIAN_CODENAME=""
DISTRO_FAMILY=unknown      # debian arch fedora suse void gentoo nixos unknown
DISTRO_BASE=""             # debian family: ubuntu | debian (what the repositories really are)
DISTRO_BASE_VER=""         # e.g. 26.04 (Ubuntu base) or 13 / 14 (Debian base)
DISTRO_SUPPORT=none        # full | experimental | none
DISTRO_SUPPORT_LABEL=Brak  # Pełne | Eksperymentalne | Brak
DISTRO_NOTE=""             # one short line for the TUI / dry run
DISTRO_PM=""               # apt pacman dnf zypper xbps emerge nix
DISTRO_QS_EXPECT=source    # pkg copr aur auto source manual – what we expect without asking the repo
DISTRO_HYPR_SRC=none       # official backports copr thirdparty manual none
DISTRO_APT_TARGET=""       # Debian 13: trixie-backports (for quickshell / hyprland)

# Ubuntu codename -> version (for Mint, Pop!_OS, elementary, Zorin … via UBUNTU_CODENAME).
_ubuntu_ver_of() {
    case "$1" in
        jammy) REPLY=22.04 ;; noble) REPLY=24.04 ;; oracular) REPLY=24.10 ;;
        plucky) REPLY=25.04 ;; questing) REPLY=25.10 ;; resolute) REPLY=26.04 ;;
        stonking) REPLY=26.10 ;; *) REPLY="" ;;
    esac
}
_debian_ver_of() {
    case "$1" in
        bullseye) REPLY=11 ;; bookworm) REPLY=12 ;; trixie) REPLY=13 ;; forky|sid) REPLY=14 ;;
        *) REPLY="" ;;
    esac
}

_has_word() { [[ " $1 " == *" $2 "* ]]; }

# distro_detect [os-release file]  (LUASHELL_OS_RELEASE overrides /etc/os-release)
distro_detect() {
    local f="${1:-${LUASHELL_OS_RELEASE:-/etc/os-release}}" ids
    DISTRO_ID=unknown DISTRO_LIKE="" DISTRO_VERSION="" DISTRO_CODENAME="" DISTRO_NAME=unknown
    DISTRO_UBUNTU_CODENAME="" DISTRO_DEBIAN_CODENAME="" DISTRO_APT_TARGET=""
    if [[ -r "$f" ]]; then
        local line k v
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ "$line" =~ ^([A-Z_]+)=(.*)$ ]] || continue
            k="${BASH_REMATCH[1]}" v="${BASH_REMATCH[2]}"
            v="${v#\"}"; v="${v%\"}"; v="${v#\'}"; v="${v%\'}"
            case "$k" in
                ID) DISTRO_ID="$v" ;;
                ID_LIKE) DISTRO_LIKE="$v" ;;
                VERSION_ID) DISTRO_VERSION="$v" ;;
                VERSION_CODENAME) DISTRO_CODENAME="$v" ;;
                PRETTY_NAME) DISTRO_NAME="$v" ;;
                UBUNTU_CODENAME) DISTRO_UBUNTU_CODENAME="$v" ;;
                DEBIAN_CODENAME) DISTRO_DEBIAN_CODENAME="$v" ;;
            esac
        done <"$f"
        [[ "$DISTRO_NAME" != unknown ]] || DISTRO_NAME="$DISTRO_ID"
    fi
    ids="$DISTRO_ID $DISTRO_LIKE"

    DISTRO_FAMILY=unknown DISTRO_BASE="" DISTRO_BASE_VER=""
    case "$DISTRO_ID" in
        ubuntu|debian|linuxmint|pop|elementary|zorin|neon|kubuntu|tuxedo|raspbian) DISTRO_FAMILY=debian ;;
        arch|endeavouros|cachyos|manjaro|garuda|archcraft|artix|rebornos) DISTRO_FAMILY=arch ;;
        fedora|nobara|ultramarine|bazzite) DISTRO_FAMILY=fedora ;;
        opensuse-tumbleweed|opensuse-slowroll|opensuse-leap|opensuse|suse|sles) DISTRO_FAMILY=suse ;;
        void) DISTRO_FAMILY=void ;;
        gentoo|funtoo) DISTRO_FAMILY=gentoo ;;
        nixos) DISTRO_FAMILY=nixos ;;
        *)
            if _has_word "$ids" ubuntu || _has_word "$ids" debian; then DISTRO_FAMILY=debian
            elif _has_word "$ids" arch || _has_word "$ids" archlinux; then DISTRO_FAMILY=arch
            elif _has_word "$ids" fedora && ! _has_word "$ids" rhel; then DISTRO_FAMILY=fedora
            elif _has_word "$ids" suse || _has_word "$ids" opensuse || _has_word "$ids" opensuse-tumbleweed; then DISTRO_FAMILY=suse
            elif _has_word "$ids" gentoo; then DISTRO_FAMILY=gentoo
            fi ;;
    esac

    DISTRO_SUPPORT=experimental DISTRO_NOTE="" DISTRO_QS_EXPECT=source DISTRO_HYPR_SRC=official
    case "$DISTRO_FAMILY" in
        debian)
            DISTRO_PM=apt
            if [[ "$DISTRO_ID" == ubuntu ]]; then
                DISTRO_BASE=ubuntu DISTRO_BASE_VER="$DISTRO_VERSION"
            elif [[ -n "$DISTRO_UBUNTU_CODENAME" ]] || _has_word "$ids" ubuntu; then
                DISTRO_BASE=ubuntu
                _ubuntu_ver_of "${DISTRO_UBUNTU_CODENAME:-$DISTRO_CODENAME}"; DISTRO_BASE_VER="$REPLY"
                # Pop!_OS uses Ubuntu's version numbers.
                [[ -n "$DISTRO_BASE_VER" || "$DISTRO_ID" != pop ]] || DISTRO_BASE_VER="$DISTRO_VERSION"
            else
                DISTRO_BASE=debian
                if [[ "$DISTRO_ID" == debian && "$DISTRO_VERSION" =~ ^[0-9]+$ ]]; then DISTRO_BASE_VER="$DISTRO_VERSION"
                else _debian_ver_of "${DISTRO_DEBIAN_CODENAME:-$DISTRO_CODENAME}"; DISTRO_BASE_VER="$REPLY"
                fi
                # testing/sid have no VERSION_ID
                [[ -n "$DISTRO_BASE_VER" || "$DISTRO_ID" != debian ]] || DISTRO_BASE_VER=14
            fi
            if [[ $DISTRO_BASE == ubuntu ]]; then
                case "$DISTRO_BASE_VER" in
                    26.04) DISTRO_QS_EXPECT=source ;;
                    26.10) DISTRO_QS_EXPECT=pkg ;;
                    25.04|25.10) DISTRO_QS_EXPECT=source ;;
                    *)
                        if [[ "${DISTRO_BASE_VER%%.*}" =~ ^[0-9]+$ ]] && (( ${DISTRO_BASE_VER%%.*} > 26 )); then
                            DISTRO_QS_EXPECT=pkg
                        else
                            DISTRO_SUPPORT=none DISTRO_NOTE="baza Ubuntu ${DISTRO_BASE_VER:-?} – za stare Qt / brak Hyprlanda"
                        fi ;;
                esac
                if [[ $DISTRO_SUPPORT != none ]]; then
                    if [[ "$DISTRO_ID" == ubuntu && ( "$DISTRO_BASE_VER" == 26.04 || "$DISTRO_BASE_VER" == 26.10 ) ]]; then
                        DISTRO_SUPPORT=full DISTRO_NOTE="główna platforma instalatora"
                    elif [[ "$DISTRO_ID" == ubuntu ]]; then
                        DISTRO_NOTE="wydanie bez wsparcia Canonical / nietestowane"
                    else
                        DISTRO_NOTE="pochodna Ubuntu $DISTRO_BASE_VER – pakiety jak w Ubuntu"
                    fi
                fi
            else
                case "$DISTRO_BASE_VER" in
                    13) DISTRO_QS_EXPECT=pkg DISTRO_HYPR_SRC=backports DISTRO_APT_TARGET=trixie-backports
                        DISTRO_NOTE="Quickshell i Hyprland z trixie-backports" ;;
                    14) DISTRO_QS_EXPECT=pkg DISTRO_NOTE="testing/sid: quickshell i hyprland w repo" ;;
                    *) DISTRO_SUPPORT=none DISTRO_NOTE="Debian ${DISTRO_BASE_VER:-?}: Qt < 6.6, brak Hyprlanda" ;;
                esac
            fi ;;
        arch)
            DISTRO_PM=pacman DISTRO_QS_EXPECT=pkg
            DISTRO_NOTE="quickshell i hyprland w [extra]" ;;
        fedora)
            DISTRO_PM=dnf DISTRO_QS_EXPECT=copr DISTRO_HYPR_SRC=copr
            DISTRO_NOTE="Quickshell z COPR $QS_COPR, Hyprland z COPR"
            if [[ "$DISTRO_VERSION" =~ ^[0-9]+$ ]] && (( DISTRO_VERSION < 42 )); then
                DISTRO_SUPPORT=none DISTRO_NOTE="Fedora $DISTRO_VERSION: wydanie bez wsparcia (EOL)"
            fi ;;
        suse)
            DISTRO_PM=zypper DISTRO_QS_EXPECT=auto
            DISTRO_NOTE="hyprland w repo OSS; Quickshell z repo albo build"
            if [[ "$DISTRO_ID" == opensuse-leap || "$DISTRO_ID" == sles ]]; then
                DISTRO_SUPPORT=none DISTRO_HYPR_SRC=none DISTRO_NOTE="Leap/SLES: brak Hyprlanda, za stare biblioteki"
            fi ;;
        void)
            DISTRO_PM=xbps DISTRO_QS_EXPECT=auto DISTRO_HYPR_SRC=thirdparty
            DISTRO_NOTE="Hyprland tylko z zewnętrznego repo; Quickshell z repo albo build" ;;
        gentoo)
            DISTRO_PM=emerge DISTRO_QS_EXPECT=manual DISTRO_HYPR_SRC=manual DISTRO_SUPPORT=none
            DISTRO_NOTE="ręcznie: GURU (quickshell) + hyproverlay (hyprland)" ;;
        nixos)
            DISTRO_PM=nix DISTRO_QS_EXPECT=manual DISTRO_HYPR_SRC=manual DISTRO_SUPPORT=none
            DISTRO_NOTE="ręcznie: nixpkgs quickshell + programs.hyprland" ;;
        *)
            DISTRO_PM="" DISTRO_QS_EXPECT=source DISTRO_HYPR_SRC=none DISTRO_SUPPORT=none
            DISTRO_NOTE="nieznana dystrybucja – tylko --force (build ze źródeł)" ;;
    esac
    case "$DISTRO_SUPPORT" in
        full) DISTRO_SUPPORT_LABEL="Pełne" ;;
        experimental) DISTRO_SUPPORT_LABEL="Eksperymentalne" ;;
        *) DISTRO_SUPPORT_LABEL="Brak" ;;
    esac
    return 0
}

# Human-readable package manager name.
distro_pm_label() {
    case "$DISTRO_PM" in
        apt) REPLY=apt ;; pacman) REPLY=pacman ;; dnf) REPLY=dnf ;; zypper) REPLY=zypper ;;
        xbps) REPLY=xbps ;; emerge) REPLY=emerge ;; nix) REPLY=nix ;; *) REPLY="menedżer pakietów" ;;
    esac
}

# ───────────────────────────────────────────────────────── package manager commands ──
# PM_CMD=(…) – the command (without sudo) for: install | update | install-target (apt -t …).
# Every command is non-interactive: install.sh asks for confirmation itself.
distro_pm_cmd() {
    PM_CMD=()
    case "$DISTRO_PM:$1" in
        apt:update) PM_CMD=(apt-get update -qq) ;;
        apt:install) PM_CMD=(apt-get install -y) ;;
        apt:install-target) PM_CMD=(apt-get install -y -t "$DISTRO_APT_TARGET") ;;
        # Arch: no partial upgrades – install together with a full system upgrade.
        pacman:update) PM_CMD=() ;;
        pacman:install) PM_CMD=(pacman -Syu --needed --noconfirm) ;;
        dnf:update) PM_CMD=(dnf makecache -q) ;;
        dnf:install) PM_CMD=(dnf install -y) ;;
        zypper:update) PM_CMD=(zypper --non-interactive refresh) ;;
        zypper:install) PM_CMD=(zypper --non-interactive install) ;;
        xbps:update) PM_CMD=(xbps-install -S) ;;
        xbps:install) PM_CMD=(xbps-install -Sy) ;;
    esac
    return 0
}

# One line, as shown to the user (dry run, TUI summary): "sudo pacman -Syu --needed --noconfirm"
distro_install_cmdline() {
    distro_pm_cmd install
    if [[ ${#PM_CMD[@]} -gt 0 ]]; then REPLY="sudo ${PM_CMD[*]}"; else REPLY=""; fi
}

pm_present() {
    case "$DISTRO_PM" in
        apt) command -v apt-get >/dev/null && command -v apt-cache >/dev/null ;;
        pacman) command -v pacman >/dev/null ;;
        dnf) command -v dnf >/dev/null ;;
        zypper) command -v zypper >/dev/null ;;
        xbps) command -v xbps-install >/dev/null && command -v xbps-query >/dev/null ;;
        *) return 1 ;;
    esac
}

# Candidate (repository) version of a package, empty when the repo has none.
pm_candidate() {
    local p="$1"
    case "$DISTRO_PM" in
        apt) apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/ && $2 != "(none)" {print $2; exit}' ;;
        pacman) LC_ALL=C pacman -Si "$p" 2>/dev/null | awk -F': *' '/^Version/ {print $2; exit}' ;;
        dnf) dnf repoquery -q --latest-limit=1 --qf '%{version}\n' "$p" 2>/dev/null | head -n1 ;;
        zypper)
            LC_ALL=C zypper --non-interactive --no-refresh info "$p" 2>/dev/null \
                | awk -F': *' '/^Version/ {print $2; exit}' ;;
        xbps) xbps-query -R --property=pkgver "$p" 2>/dev/null | sed 's/.*-\([^-]*\)$/\1/' ;;
    esac
}
pm_available() { [[ -n "$(pm_candidate "$1")" ]]; }
pm_installed() {
    local p="$1"
    case "$DISTRO_PM" in
        apt) dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed' ;;
        pacman) pacman -Q "$p" >/dev/null 2>&1 ;;
        dnf|zypper) rpm -q --whatprovides "$p" >/dev/null 2>&1 ;;
        xbps) xbps-query "$p" >/dev/null 2>&1 ;;
        *) return 1 ;;
    esac
}

# Upstream part of a package version: 1:6.10.2+dfsg-3 -> 6.10.2, 6.10.1-2.fc44 -> 6.10.1,
# 6.10.1_1 -> 6.10.1 (xbps), 0.2.1^git20260209 -> 0.2.1 (rpm).
upstream_ver() {
    local v="${1#*:}"
    v="${v%%-*}"; v="${v%%_*}"; v="${v%%^*}"; v="${v%%~*}"
    printf '%s' "${v%%+*}"
}
# ver_ge A B: A >= B (version sort; no dpkg needed)
ver_ge() { [[ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n1)" == "$2" ]]; }

# ─────────────────────────────────────────────────────────────────── package names ──
# Fills: RUNTIME_PKGS RUNTIME_OPT_PKGS BUILD_PKGS BUILD_OPT_PKGS HYPR_PKGS
#        QT_DEV_PKG WLPROTO_PKG CPPTRACE_PKG NOTIFY_PKGS
# Runtime: Qt 6 QML modules (QtQuick, Layouts, Controls, Shapes, Effects, Qt5Compat
# GraphicalEffects), Wayland, SVG, PipeWire, UPower, NetworkManager, brightnessctl, BlueZ,
# notify-send, freedesktop sound theme (timer), cava (visualiser), fonts (Inter, JetBrains
# Mono), icon themes; optional: pw-play, zenity (.lrc picker), emoji font, hyprlock, XDPH.
# Build: see BUILD.md (cmake, ninja, Qt base/declarative/wayland/svg/shadertools incl.
# private headers, CLI11, wayland + protocols, pipewire, pam, polkit + glib, libdrm, gbm,
# vulkan headers, jemalloc, libxcb; optional cpptrace for the crash handler).
distro_packages() {
    RUNTIME_PKGS=() RUNTIME_OPT_PKGS=() BUILD_PKGS=() BUILD_OPT_PKGS=() HYPR_PKGS=(hyprland)
    QT_DEV_PKG="" WLPROTO_PKG="" CPPTRACE_PKG="" NOTIFY_PKGS=(mako dunst)
    case "$DISTRO_FAMILY" in
        debian)
            RUNTIME_PKGS=(
                qml6-module-qtquick qml6-module-qtquick-layouts qml6-module-qtquick-controls
                qml6-module-qtquick-window qml6-module-qtquick-templates qml6-module-qtqml-workerscript
                qml6-module-qt5compat-graphicaleffects qml6-module-qtquick-effects qt6-wayland libqt6svg6
                pipewire wireplumber pipewire-pulse upower network-manager brightnessctl
                # czcionki: Inter (tekst interfejsu), JetBrains Mono (+ Nerd Font pobierany osobno)
                fonts-inter fonts-jetbrains-mono fontconfig curl xz-utils git
                # motywy ikon aplikacji (launcher, tray, powiadomienia) – zob. "//@ pragma IconTheme" w shell.qml
                papirus-icon-theme adwaita-icon-theme hicolor-icon-theme
                # kształty (winyl, wykresy), Bluetooth, notify-send, dźwięki minutnika, wizualizer
                qml6-module-qtquick-shapes bluez libnotify-bin sound-theme-freedesktop cava
            )
            # pipewire-bin: pw-play (dźwięk minutnika), zenity: okno wyboru pliku .lrc
            RUNTIME_OPT_PKGS=(qt6-svg-plugins pipewire-bin zenity
                fonts-noto-color-emoji hyprlock xdg-desktop-portal-hyprland)
            BUILD_PKGS=(
                build-essential cmake ninja-build pkg-config spirv-tools
                qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-declarative-private-dev
                qt6-wayland-dev qt6-wayland-private-dev qt6-shadertools-dev qt6-svg-dev
                libcli11-dev libwayland-dev libwayland-bin wayland-protocols
                libpipewire-0.3-dev libpam0g-dev libpolkit-agent-1-dev libpolkit-gobject-1-dev
                libglib2.0-dev libdrm-dev libgbm-dev libegl-dev libgles-dev libvulkan-dev
                # OpenGL headers/libs for Qt6Gui's WrapOpenGL: normally pulled in by qt6-base-dev,
                # but Qt from third-party PPAs may not depend on them
                libgl-dev libglx-dev libopengl-dev
                libjemalloc-dev libxcb1-dev
            )
            BUILD_OPT_PKGS=(qt6-wayland-dev-tools libcpptrace-dev)
            QT_DEV_PKG=qt6-base-dev WLPROTO_PKG=wayland-protocols CPPTRACE_PKG=libcpptrace-dev
            NOTIFY_PKGS=(mako-notifier dunst) ;;
        arch)
            RUNTIME_PKGS=(
                qt6-base qt6-declarative qt6-wayland qt6-svg qt6-5compat
                pipewire wireplumber upower networkmanager brightnessctl
                inter-font ttf-jetbrains-mono fontconfig curl xz git
                adwaita-icon-theme hicolor-icon-theme
                bluez bluez-utils libnotify cava
            )
            # pipewire-pulse conflicts with pulseaudio – optional so --noconfirm never removes it.
            RUNTIME_OPT_PKGS=(pipewire-pulse papirus-icon-theme sound-theme-freedesktop zenity
                noto-fonts-emoji hyprlock xdg-desktop-portal-hyprland)
            BUILD_PKGS=(
                base-devel cmake ninja pkgconf spirv-tools qt6-shadertools cli11
                wayland wayland-protocols libpipewire pam polkit glib2 libdrm mesa
                vulkan-headers jemalloc libxcb
            )
            BUILD_OPT_PKGS=(cpptrace)
            QT_DEV_PKG=qt6-base WLPROTO_PKG=wayland-protocols CPPTRACE_PKG=cpptrace ;;
        fedora)
            RUNTIME_PKGS=(
                qt6-qtbase qt6-qtdeclarative qt6-qtwayland qt6-qtsvg qt6-qt5compat
                pipewire wireplumber pipewire-pulseaudio upower NetworkManager brightnessctl
                fontconfig curl xz git adwaita-icon-theme hicolor-icon-theme bluez libnotify
            )
            RUNTIME_OPT_PKGS=(rsms-inter-fonts jetbrains-mono-fonts papirus-icon-theme
                sound-theme-freedesktop cava pipewire-utils zenity google-noto-color-emoji-fonts
                hyprlock xdg-desktop-portal-hyprland)
            BUILD_PKGS=(
                gcc-c++ cmake ninja-build pkgconf-pkg-config spirv-tools
                qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel
                qt6-qtwayland-devel qt6-qtshadertools-devel qt6-qtsvg-devel cli11-devel
                wayland-devel wayland-protocols-devel pipewire-devel pam-devel polkit-devel
                glib2-devel libdrm-devel mesa-libgbm-devel vulkan-headers jemalloc-devel libxcb-devel
            )
            BUILD_OPT_PKGS=(cpptrace-devel)
            QT_DEV_PKG=qt6-qtbase-devel WLPROTO_PKG=wayland-protocols-devel CPPTRACE_PKG=cpptrace-devel ;;
        suse)
            RUNTIME_PKGS=(
                qt6-declarative-imports qt6-wayland qt6-qt5compat-imports
                pipewire wireplumber pipewire-pulseaudio upower NetworkManager brightnessctl
                fontconfig curl xz git adwaita-icon-theme hicolor-icon-theme bluez libnotify-tools
            )
            RUNTIME_OPT_PKGS=(qt6-svg-imports inter-fonts jetbrains-mono-fonts papirus-icon-theme
                sound-theme-freedesktop cava pipewire-tools zenity google-noto-coloremoji-fonts
                hyprlock xdg-desktop-portal-hyprland)
            BUILD_PKGS=(
                gcc-c++ cmake ninja pkgconf spirv-tools
                qt6-base-devel qt6-base-private-devel qt6-declarative-devel qt6-declarative-private-devel
                qt6-wayland-devel qt6-wayland-private-devel qt6-shadertools-devel qt6-svg-devel
                cli11-devel wayland-devel wayland-protocols-devel pipewire-devel pam-devel
                polkit-devel glib2-devel libdrm-devel libgbm-devel vulkan-headers jemalloc-devel libxcb-devel
            )
            BUILD_OPT_PKGS=(cpptrace-devel)
            QT_DEV_PKG=qt6-base-devel WLPROTO_PKG=wayland-protocols-devel CPPTRACE_PKG=cpptrace-devel ;;
        void)
            RUNTIME_PKGS=(
                qt6-base qt6-declarative qt6-wayland qt6-svg qt6-qt5compat
                pipewire wireplumber upower NetworkManager brightnessctl
                fontconfig curl xz git adwaita-icon-theme hicolor-icon-theme bluez libnotify
            )
            RUNTIME_OPT_PKGS=(font-inter font-jetbrains-mono papirus-icon-theme
                sound-theme-freedesktop cava zenity noto-fonts-emoji hyprlock xdg-desktop-portal-hyprland)
            BUILD_PKGS=(
                base-devel cmake ninja pkg-config SPIRV-Tools
                qt6-base-devel qt6-base-private-devel qt6-declarative-devel qt6-declarative-private-devel
                qt6-wayland-devel qt6-wayland-private-devel qt6-shadertools-devel qt6-svg-devel
                CLI11 wayland-devel wayland-protocols pipewire-devel pam-devel polkit-devel
                glib-devel libdrm-devel libgbm-devel Vulkan-Headers jemalloc-devel libxcb-devel
            )
            BUILD_OPT_PKGS=(cpptrace-devel)
            QT_DEV_PKG=qt6-base-devel WLPROTO_PKG=wayland-protocols CPPTRACE_PKG=cpptrace-devel ;;
    esac
    return 0
}

# Generic list for an unknown distribution (--force): what a source build needs.
distro_generic_needs() {
    cat <<'EOF'
  • kompilator C++20 (gcc/clang), cmake, ninja, pkg-config, spirv-tools
  • Qt >= 6.6: base, declarative, wayland, svg, shadertools – z nagłówkami prywatnymi
  • CLI11, wayland + wayland-scanner + wayland-protocols, libdrm, gbm, nagłówki Vulkan
  • pipewire (libpipewire-0.3), pam, polkit + glib, jemalloc, libxcb (opcjonalnie cpptrace)
  • w czasie działania: moduły QML (QtQuick, Layouts, Controls, Shapes, Effects,
    Qt5Compat.GraphicalEffects), PipeWire, UPower, NetworkManager, brightnessctl, BlueZ,
    notify-send, czcionki Inter i JetBrains Mono, motyw ikon (Papirus / Adwaita)
EOF
}

# Manual instructions for distributions without an automatic path (NixOS, Gentoo) and for
# Hyprland from a third-party repository (Void). Printed by install.sh and the README.
distro_manual_instructions() {
    case "$DISTRO_FAMILY" in
        nixos)
            cat <<'EOF'
NixOS – dodaj do configuration.nix (albo home-manager), potem `sudo nixos-rebuild switch`:

    programs.hyprland.enable = true;
    environment.systemPackages = with pkgs; [
      quickshell cava brightnessctl libnotify zenity
      inter jetbrains-mono nerd-fonts.jetbrains-mono papirus-icon-theme
      kdePackages.qt5compat kdePackages.qtsvg sound-theme-freedesktop
    ];
    services.upower.enable = true;
    hardware.bluetooth.enable = true;
    networking.networkmanager.enable = true;

Następnie skopiuj konfigurację powłoki (bez menedżera pakietów):

    ./install.sh --no-deps --hypr-config
EOF
            ;;
        gentoo)
            cat <<'EOF'
Gentoo – Quickshell jest w nakładce GURU, Hyprland w hyproverlay:

    sudo eselect repository enable guru hyproverlay
    sudo emaint sync -r guru && sudo emaint sync -r hyproverlay
    echo 'gui-apps/quickshell ~amd64' | sudo tee /etc/portage/package.accept_keywords/quickshell
    sudo emerge --ask gui-wm/hyprland gui-apps/quickshell gui-apps/hyprlock \
        media-sound/cava app-misc/brightnessctl x11-libs/libnotify gnome-extra/zenity \
        media-fonts/inter media-fonts/jetbrains-mono x11-themes/papirus-icon-theme \
        dev-qt/qt5compat dev-qt/qtsvg sys-power/upower net-misc/networkmanager

(Na arm64 zamień ~amd64 na ~arm64.) Następnie:

    ./install.sh --no-deps --hypr-config
EOF
            ;;
        void)
            cat <<'EOF'
Void Linux nie ma Hyprlanda w oficjalnych repozytoriach. Zewnętrzne repozytorium
(github.com/Event-Horizon-VL/blackhole-vl, za wiki Hyprlanda):

    sudo cp /usr/share/xbps.d/00-repository-main.conf /etc/xbps.d/
    sudo sed -i "1i repository=https://mirror.black-hole.dev/$(xbps-uhelper arch)" \
        /etc/xbps.d/00-repository-main.conf
    sudo xbps-install -S hyprland xdg-desktop-portal-hyprland
EOF
            ;;
        fedora)
            cat <<EOF
Fedora nie ma Hyprlanda w oficjalnych repozytoriach (od F43). Wiki Hyprlanda poleca COPR:

    sudo dnf copr enable $HYPR_COPR
    sudo dnf install hyprland

(albo: ./install.sh --with-hyprland – zrobi to samo po pytaniu)
EOF
            ;;
    esac
}
