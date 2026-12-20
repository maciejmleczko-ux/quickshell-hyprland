#!/usr/bin/env bash
# hyprshell – instalator dla Ubuntu
# https://github.com/maciejmleczko-ux/quickshell-hyprland
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "$SCRIPT_DIR/scripts/common.sh"

# ----------------------------------------------------------------- defaults --
# Najnowszy tag Quickshell sprawdzony w chwili pisania (2026-12).
QS_REF_DEFAULT="v0.3.2"
QS_REPO="${HYPRSHELL_QS_REPO:-https://github.com/quickshell-mirror/quickshell.git}"
QS_PREFIX="${HYPRSHELL_PREFIX:-/usr/local}"
QS_SRC_DIR="$HS_CACHE_DIR/quickshell-src"
QT_MIN="6.6"
WLPROTO_MIN="1.41"
NERD_FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz"
NERD_FONT_DIR="$XDG_DATA_HOME/fonts/JetBrainsMonoNerd"
# Folder scanned by the wallpaper picker (config/services/Wallpaper.qml).
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

DO_DEPS=1
DO_BUILD=1
DO_REBUILD=0
DO_HYPR_CONFIG=0
DO_FONTS=1
FROM_SOURCE=0
FORCE=0
ASSUME_YES=0
QS_REF="$QS_REF_DEFAULT"

SUMMARY=()
summary() { SUMMARY+=("$*"); }

usage() {
    cat <<EOF
${C_BOLD}hyprshell – instalator (Ubuntu)${C_RESET}

Użycie: ./install.sh [opcje]

  --help                    pokaż tę pomoc
  --no-deps                 tylko skopiuj konfigurację (bez apt, bez budowania, bez fontów)
  --no-build                nie instaluj/nie buduj Quickshell (zakłada, że 'qs' już jest)
  --rebuild                 zbuduj Quickshell ponownie, nawet jeśli 'qs' już istnieje
  --from-source             buduj ze źródeł nawet gdy Ubuntu ma pakiet 'quickshell'
  --quickshell-ref <ref>    tag/gałąź Quickshell do zbudowania
                            (domyślnie: ${QS_REF_DEFAULT}; 'latest' = najnowszy tag)
  --hypr-config             dopisz dołączenie hyprshell do hyprland.conf / hyprland.lua
                            (z kopią zapasową)
  --no-fonts                nie pobieraj JetBrainsMono Nerd Font
  --yes, -y                 tryb nieinteraktywny (odpowiada "tak" na pytania)
  --force                   pozwól na nieobsługiwaną dystrybucję / wersję

Zmienne środowiskowe:
  HYPRSHELL_QS_REPO   repozytorium git Quickshell (domyślnie: ${QS_REPO})
  HYPRSHELL_PREFIX    prefiks instalacji Quickshell (domyślnie: ${QS_PREFIX})
  HYPRSHELL_JOBS      liczba równoległych zadań kompilacji (domyślnie: nproc)
EOF
}

# -------------------------------------------------------------------- args --
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --no-deps) DO_DEPS=0; DO_BUILD=0; DO_FONTS=0 ;;
        --no-build) DO_BUILD=0 ;;
        --rebuild) DO_REBUILD=1 ;;
        --from-source) FROM_SOURCE=1 ;;
        --hypr-config) DO_HYPR_CONFIG=1 ;;
        --no-fonts) DO_FONTS=0 ;;
        -y|--yes) ASSUME_YES=1 ;;
        --force) FORCE=1 ;;
        --quickshell-ref)
            [[ $# -ge 2 && -n "$2" ]] || die "--quickshell-ref wymaga argumentu"
            QS_REF="$2"; shift ;;
        --quickshell-ref=*) QS_REF="${1#*=}"; [[ -n "$QS_REF" ]] || die "--quickshell-ref wymaga argumentu" ;;
        *) usage >&2; die "Nieznana opcja: $1" ;;
    esac
    shift
done
export ASSUME_YES

# ------------------------------------------------------------------ checks --
[[ $EUID -ne 0 ]] || die "Nie uruchamiaj jako root – skrypt sam wywoła sudo tam, gdzie trzeba."
[[ -f "$SCRIPT_DIR/config/shell.qml" ]] || die "Brak $SCRIPT_DIR/config/shell.qml – uruchom skrypt z katalogu repozytorium."

OS_ID=unknown OS_LIKE='' OS_VERSION='' OS_CODENAME='' OS_NAME=unknown
detect_os() {
    if [[ -r /etc/os-release ]]; then
        # shellcheck source=/dev/null
        OS_ID="$(. /etc/os-release; printf '%s' "${ID:-unknown}")"
        # shellcheck source=/dev/null
        OS_LIKE="$(. /etc/os-release; printf '%s' "${ID_LIKE:-}")"
        # shellcheck source=/dev/null
        OS_VERSION="$(. /etc/os-release; printf '%s' "${VERSION_ID:-}")"
        # shellcheck source=/dev/null
        OS_CODENAME="$(. /etc/os-release; printf '%s' "${VERSION_CODENAME:-}")"
        # shellcheck source=/dev/null
        OS_NAME="$(. /etc/os-release; printf '%s' "${PRETTY_NAME:-$OS_ID}")"
    fi
}

check_os() {
    step "Sprawdzanie systemu"
    detect_os
    info "System: $OS_NAME${OS_CODENAME:+ ($OS_CODENAME)}"
    if [[ "$OS_ID" == ubuntu ]]; then
        case "$OS_VERSION" in
            24.04)
                err "Ubuntu 24.04 LTS nie jest obsługiwane:"
                err "  • Qt w repozytoriach to 6.4.2, a Quickshell wymaga Qt >= $QT_MIN,"
                err "  • Hyprland nie jest spakowany dla 24.04 (noble)."
                err "Zalecane: aktualizacja do Ubuntu 26.04 LTS (Qt 6.10, Hyprland 0.53 w universe)."
                [[ $FORCE == 1 ]] || exit 1
                warn "--force: kontynuuję mimo to (budowa Quickshell prawie na pewno się nie uda)." ;;
            24.10)
                err "Ubuntu 24.10 nie jest obsługiwane: wydanie bez wsparcia (EOL), a wayland-protocols"
                err "w repozytorium to 1.36 – Quickshell wymaga >= $WLPROTO_MIN."
                [[ $FORCE == 1 ]] || exit 1
                warn "--force: kontynuuję mimo to." ;;
            25.04|25.10)
                warn "Ubuntu $OS_VERSION nie jest już wspierane przez Canonical (EOL) – instaluję,"
                warn "ale rozważ aktualizację do 26.04 LTS. Hyprland w repo to 0.41.2, brak pakietu hyprlock." ;;
            26.04|26.10) ok "Obsługiwana wersja Ubuntu ($OS_VERSION)." ;;
            *)
                if [[ "${OS_VERSION%%.*}" =~ ^[0-9]+$ && "${OS_VERSION%%.*}" -gt 26 ]]; then
                    warn "Ubuntu $OS_VERSION nie było testowane – próbuję (nowsze wydania zwykle działają)."
                else
                    err "Ubuntu $OS_VERSION nie jest obsługiwane."
                    [[ $FORCE == 1 ]] || exit 1
                fi ;;
        esac
    elif [[ " $OS_LIKE " == *" ubuntu "* || " $OS_LIKE " == *" debian "* || "$OS_ID" == debian ]]; then
        warn "$OS_NAME to pochodna Debiana/Ubuntu – nazwy pakietów mogą się różnić."
        [[ $FORCE == 1 ]] || die "Uruchom z --force, aby spróbować mimo to."
    else
        die "Ten instalator obsługuje tylko Ubuntu (wykryto: $OS_NAME). Dla innych dystrybucji zainstaluj Quickshell i skopiuj ./config ręcznie (patrz README)."
    fi
    command -v apt-get >/dev/null || die "Brak apt-get."
}

# ------------------------------------------------------------------- apt ----
SUDO=sudo
apt_updated=0
apt_update() {
    if [[ $apt_updated == 0 ]]; then
        info "sudo apt-get update"
        $SUDO apt-get update -qq
        apt_updated=1
    fi
}
pkg_available() { [[ -n "$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ && $2 != "(none)" {print $2}')" ]]; }
pkg_candidate() { apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ {print $2}'; }
pkg_installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed'; }
# Strip epoch and Debian revision: 1:6.10.2+dfsg-3 -> 6.10.2
upstream_ver() { local v="${1#*:}"; v="${v%%-*}"; printf '%s' "${v%%+*}"; }
ver_ge() { dpkg --compare-versions "$1" ge "$2"; }

apt_install() {
    local missing=() p
    for p in "$@"; do pkg_installed "$p" || missing+=("$p"); done
    if [[ ${#missing[@]} -eq 0 ]]; then ok "Wszystkie pakiety już zainstalowane."; return; fi
    info "Do zainstalowania (${#missing[@]}): ${missing[*]}"
    confirm "Zainstalować te pakiety przez apt?" y || die "Przerwano."
    $SUDO apt-get install -y "${missing[@]}"
    summary "apt: zainstalowano ${#missing[@]} pakietów"
}

# Required packages must exist; optional ones are silently skipped.
REQ_PKGS=() OPT_PKGS=()
add_req() { REQ_PKGS+=("$@"); }
add_opt() { OPT_PKGS+=("$@"); }
resolve_pkgs() {
    local p out=() missing=()
    for p in "${REQ_PKGS[@]}"; do
        if pkg_available "$p"; then out+=("$p"); else missing+=("$p"); fi
    done
    for p in "${OPT_PKGS[@]}"; do
        if pkg_available "$p"; then out+=("$p"); else info "Pomijam niedostępny pakiet opcjonalny: $p"; fi
    done
    if [[ ${#missing[@]} -gt 0 ]]; then
        err "Brak wymaganych pakietów w repozytoriach: ${missing[*]}"
        err "Upewnij się, że repozytorium 'universe' jest włączone: sudo add-apt-repository universe"
        exit 1
    fi
    RESOLVED_PKGS=("${out[@]}")
}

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
    libjemalloc-dev libxcb1-dev
)
BUILD_OPT_PKGS=(qt6-wayland-dev-tools libcpptrace-dev)

# Decides how Quickshell is obtained: none | apt | source
QS_METHOD=none
decide_quickshell_method() {
    if [[ $DO_BUILD == 0 ]]; then QS_METHOD=none; return; fi
    if command -v qs >/dev/null && [[ $DO_REBUILD == 0 ]]; then
        ok "Quickshell już zainstalowany: $(command -v qs) ($(qs --version 2>/dev/null | head -n1 || echo '?'))"
        info "Użyj --rebuild, aby zbudować ponownie."
        QS_METHOD=none; return
    fi
    if [[ $FROM_SOURCE == 0 ]] && pkg_available quickshell; then
        info "Ubuntu ma pakiet quickshell ($(pkg_candidate quickshell)) – instaluję z apt (--from-source, aby budować)."
        QS_METHOD=apt; return
    fi
    QS_METHOD=source
}

check_build_versions() {
    local qt wp
    qt="$(upstream_ver "$(pkg_candidate qt6-base-dev)")"
    wp="$(upstream_ver "$(pkg_candidate wayland-protocols)")"
    info "Qt w repozytorium: ${qt:-brak}, wayland-protocols: ${wp:-brak}"
    if [[ -z "$qt" ]] || ! ver_ge "$qt" "$QT_MIN"; then
        err "Quickshell wymaga Qt >= $QT_MIN, a repozytorium ma ${qt:-brak}. Zaktualizuj Ubuntu (zalecane 26.04 LTS)."
        [[ $FORCE == 1 ]] || exit 1
    fi
    if [[ -z "$wp" ]] || ! ver_ge "$wp" "$WLPROTO_MIN"; then
        err "Quickshell wymaga wayland-protocols >= $WLPROTO_MIN, a repozytorium ma ${wp:-brak}."
        [[ $FORCE == 1 ]] || exit 1
    fi
}

install_deps() {
    step "Zależności systemowe (apt)"
    apt_update
    decide_quickshell_method
    REQ_PKGS=("${RUNTIME_PKGS[@]}")
    OPT_PKGS=("${RUNTIME_OPT_PKGS[@]}")
    if ! command -v Hyprland >/dev/null && ! command -v hyprland >/dev/null; then
        if pkg_available hyprland; then
            add_req hyprland
            info "Hyprland nie jest zainstalowany – dodaję pakiet hyprland ($(pkg_candidate hyprland))."
        else
            warn "Hyprland nie jest zainstalowany i nie ma go w repozytoriach tego wydania."
            warn "Zainstaluj go samodzielnie (patrz https://wiki.hypr.land/Getting-Started/Installation/)."
        fi
    fi
    case "$QS_METHOD" in
        apt) add_req quickshell ;;
        source)
            check_build_versions
            add_req "${BUILD_PKGS[@]}"
            add_opt "${BUILD_OPT_PKGS[@]}" ;;
    esac
    resolve_pkgs
    apt_install "${RESOLVED_PKGS[@]}"
}

# -------------------------------------------------------------- quickshell --
resolve_ref() {
    if [[ "$QS_REF" == latest ]]; then
        QS_REF="$(git ls-remote --tags --refs --sort=-v:refname "$QS_REPO" 'v*' | head -n1 | sed 's#.*refs/tags/##')"
        [[ -n "$QS_REF" ]] || die "Nie udało się ustalić najnowszego tagu Quickshell."
        info "Najnowszy tag Quickshell: $QS_REF"
    fi
}

build_quickshell() {
    step "Budowanie Quickshell ($QS_REF) ze źródeł"
    resolve_ref
    mkdir -p "$HS_CACHE_DIR" "$HS_STATE_DIR"
    if [[ ! -d "$QS_SRC_DIR/.git" ]]; then
        info "git clone $QS_REPO"
        git clone --filter=blob:none "$QS_REPO" "$QS_SRC_DIR"
    else
        info "git fetch (istniejące źródła w $QS_SRC_DIR)"
        git -C "$QS_SRC_DIR" remote set-url origin "$QS_REPO"
        git -C "$QS_SRC_DIR" fetch --tags --force --prune origin
    fi
    if git -C "$QS_SRC_DIR" rev-parse -q --verify "refs/tags/$QS_REF^{commit}" >/dev/null; then
        git -C "$QS_SRC_DIR" -c advice.detachedHead=false checkout --force "refs/tags/$QS_REF"
    elif git -C "$QS_SRC_DIR" rev-parse -q --verify "refs/remotes/origin/$QS_REF^{commit}" >/dev/null; then
        git -C "$QS_SRC_DIR" -c advice.detachedHead=false checkout --force "origin/$QS_REF"
    elif git -C "$QS_SRC_DIR" rev-parse -q --verify "$QS_REF^{commit}" >/dev/null; then
        git -C "$QS_SRC_DIR" -c advice.detachedHead=false checkout --force "$QS_REF"
    else
        die "Nie znaleziono tagu/gałęzi '$QS_REF' w $QS_REPO."
    fi

    local -a flags=(
        -GNinja
        -DCMAKE_BUILD_TYPE=RelWithDebInfo
        -DCMAKE_INSTALL_PREFIX="$QS_PREFIX"
        "-DDISTRIBUTOR=hyprshell install.sh (Ubuntu ${OS_VERSION:-?}, source build)"
    )
    # cpptrace (crash handler) is only packaged on Ubuntu 26.10+.
    if pkg_installed libcpptrace-dev; then
        info "libcpptrace-dev dostępny – crash handler włączony."
    else
        info "Brak libcpptrace-dev w repozytorium – buduję z -DCRASH_HANDLER=OFF."
        flags+=(-DCRASH_HANDLER=OFF)
    fi

    local build_dir="$QS_SRC_DIR/build" jobs="${HYPRSHELL_JOBS:-$(nproc)}"
    # A build dir from a different ref may carry stale options; reconfigure cleanly.
    rm -f "$build_dir/CMakeCache.txt"
    cmake -S "$QS_SRC_DIR" -B "$build_dir" "${flags[@]}"
    info "Kompilacja ($jobs wątków, może potrwać kilka–kilkanaście minut)…"
    cmake --build "$build_dir" -j "$jobs"
    info "sudo cmake --install"
    $SUDO cmake --install "$build_dir"
    if [[ -f "$build_dir/install_manifest.txt" ]]; then
        cp -f "$build_dir/install_manifest.txt" "$HS_MANIFEST"
        # The 'qs' symlink is created by an install(CODE) step and is not in the manifest.
        printf '%s\n' "$QS_PREFIX/bin/qs" >>"$HS_MANIFEST"
        printf '%s\n' "$QS_REF" >"$HS_STATE_DIR/quickshell-ref"
    fi
    hash -r
    command -v qs >/dev/null || die "Po instalacji nie znaleziono 'qs' w PATH (prefiks: $QS_PREFIX)."
    ok "Quickshell zainstalowany: $(qs --version 2>/dev/null | head -n1 || echo "$QS_REF")"
    summary "Quickshell $QS_REF zbudowany i zainstalowany w $QS_PREFIX"
}

# ------------------------------------------------------------------- fonts --
install_fonts() {
    step "Czcionki"
    if fc-list 2>/dev/null | grep -qi 'JetBrainsMono Nerd Font'; then
        ok "JetBrainsMono Nerd Font już zainstalowany."
        return
    fi
    command -v curl >/dev/null || { warn "Brak curl – pomijam pobieranie Nerd Font."; return; }
    info "Pobieranie JetBrainsMono Nerd Font (github.com/ryanoasis/nerd-fonts)…"
    local tmp
    tmp="$(mktemp -d)"
    if curl -fL --retry 3 -o "$tmp/JetBrainsMono.tar.xz" "$NERD_FONT_URL"; then
        mkdir -p "$NERD_FONT_DIR"
        tar -xJf "$tmp/JetBrainsMono.tar.xz" -C "$NERD_FONT_DIR" --wildcards '*.ttf'
        fc-cache -f "$NERD_FONT_DIR" >/dev/null 2>&1 || true
        ok "Zainstalowano do $NERD_FONT_DIR"
        summary "JetBrainsMono Nerd Font → $NERD_FONT_DIR"
    else
        warn "Nie udało się pobrać Nerd Font – ikony w pasku mogą się nie wyświetlać."
    fi
    rm -rf "$tmp"
}

# ------------------------------------------------------------------ config --
# Install a file/dir to dst, backing up a differing existing one. Idempotent.
install_tree() {
    local src="$1" dst="$2" label="$3" bak
    if [[ -e "$dst" || -L "$dst" ]]; then
        if diff -rq "$src" "$dst" >/dev/null 2>&1; then
            ok "$label bez zmian ($dst)"
            return
        fi
        bak="$(backup_path "$dst")"
        info "Kopia zapasowa: $bak"
        summary "Kopia zapasowa $label: $bak"
    fi
    mkdir -p "$(dirname -- "$dst")"
    cp -a -- "$src" "$dst"
    ok "$label → $dst"
}

# Installed Hyprland version (e.g. 0.53.3), empty when unknown.
hypr_version() {
    local v=""
    if command -v Hyprland >/dev/null; then
        v="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)"
    fi
    if [[ -z "$v" ]]; then
        v="$(upstream_ver "$(dpkg-query -W -f='${Version}' hyprland 2>/dev/null || true)")"
    fi
    printf '%s' "$v"
}

# hyprshell.conf uses the layer rule syntax of Hyprland 0.53+ ("v3"). For older versions
# print a copy with the v3 line commented out and the legacy lines enabled.
legacy_layerrules() {
    sed -e 's/^layerrule = match:namespace /# &/' \
        -e 's/^# \(layerrule = \(blur\|ignorealpha [0-9.]*\|noanim\), \)/\1/' "$1"
}

install_config() {
    step "Konfiguracja hyprshell"
    install_tree "$SCRIPT_DIR/config" "$HS_CONFIG_DST" "Konfiguracja Quickshell"
    local conf_src="$SCRIPT_DIR/hypr/hyprshell.conf" hv tmp=""
    hv="$(hypr_version)"
    if [[ -n "$hv" ]] && ! ver_ge "$hv" "0.53"; then
        tmp="$(mktemp)"
        legacy_layerrules "$conf_src" > "$tmp"
        chmod 644 "$tmp"
        conf_src="$tmp"
        info "Hyprland $hv < 0.53 – reguły warstw (rozmycie paneli) w starej składni."
    fi
    install_tree "$conf_src" "$HS_HYPR_DIR/hyprshell.conf" "hyprshell.conf"
    [[ -n "$tmp" ]] && rm -f -- "$tmp"
    install_tree "$SCRIPT_DIR/hypr/hyprshell.lua" "$HS_HYPR_DIR/hyprshell.lua" "hyprshell.lua"
}

# Create the wallpaper folder; seed it with the bundled wallpapers only when it is empty.
install_wallpapers() {
    step "Tapety"
    local src="$SCRIPT_DIR/config/assets/wallpapers" f n=0
    mkdir -p "$WALLPAPER_DIR"
    if [[ -n "$(find "$WALLPAPER_DIR" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
        ok "Katalog tapet $WALLPAPER_DIR nie jest pusty – nie kopiuję domyślnych tapet."
        return
    fi
    shopt -s nullglob
    for f in "$src"/*.jpg "$src"/*.png; do
        cp -- "$f" "$WALLPAPER_DIR/" && n=$((n + 1))
    done
    shopt -u nullglob
    ok "Skopiowano domyślne tapety ($n) do $WALLPAPER_DIR"
    summary "Tapety: $WALLPAPER_DIR (SUPER+W – wybór tapety, SUPER+T – motywy)"
}

hypr_append() {
    local file="$1" line="$2" bak
    if grep -qF -- "$line" "$file"; then
        ok "$(basename -- "$file") już dołącza hyprshell."
        return
    fi
    bak="${file}.bak-$(timestamp)"
    cp -a -- "$file" "$bak"
    printf '\n%s\n%s\n' "$HYPRSHELL_MARKER" "$line" >>"$file"
    ok "Dopisano do $file: $line"
    info "Kopia zapasowa: $bak"
    summary "Hyprland: dołączono hyprshell w $file (kopia: $bak)"
}

setup_hypr_config() {
    step "Integracja z konfiguracją Hyprlanda"
    local lua="$HS_HYPR_DIR/hyprland.lua" conf="$HS_HYPR_DIR/hyprland.conf"
    if [[ -f "$lua" ]]; then
        hypr_append "$lua" 'require("hyprshell")'
        conf="$lua"
    elif [[ -f "$conf" ]]; then
        hypr_append "$conf" "source = $HS_HYPR_DIR/hyprshell.conf"
    else
        warn "Nie znaleziono $lua ani $conf."
        warn "Uruchom raz Hyprlanda (wygeneruje domyślny config) i ponów: ./install.sh --no-deps --hypr-config"
        return
    fi
    if grep -Eq '^[^#]*(exec(-once)?|exec_cmd).*\b(mako|dunst|swaync|waybar)\b' "$conf"; then
        warn "Twój $(basename -- "$conf") uruchamia mako/dunst/swaync/waybar – wyłącz je ręcznie,"
        warn "hyprshell sam jest paskiem i demonem powiadomień."
    fi
}

# Warn about wallpaper daemons started from the Hyprland config (both .conf and .lua).
check_wallpaper_autostart() {
    local f
    for f in "$HS_HYPR_DIR/hyprland.conf" "$HS_HYPR_DIR/hyprland.lua"; do
        [[ -f "$f" ]] || continue
        if grep -Eq '^[^#-]*(exec(-once)?|exec_cmd).*\b(hyprpaper|swww-daemon|swww init|swaybg)\b' "$f"; then
            warn "Twój $(basename -- "$f") uruchamia hyprpaper/swww/swaybg – usuń to z autostartu,"
            warn "hyprshell sam rysuje tapetę (inaczej będą dwie warstwy tapety)."
        fi
    done
}

check_conflicts() {
    local d running=()
    for d in mako dunst swaync; do
        pgrep -x "$d" >/dev/null 2>&1 && running+=("$d")
    done
    if [[ ${#running[@]} -gt 0 ]]; then
        warn "Działa inny demon powiadomień: ${running[*]}. hyprshell nie przejmie powiadomień,"
        warn "dopóki go nie zatrzymasz (np. pkill ${running[0]}) i nie usuniesz z autostartu."
    fi
    running=()
    for d in hyprpaper swww-daemon swaybg; do
        pgrep -x "$d" >/dev/null 2>&1 && running+=("$d")
    done
    if [[ ${#running[@]} -gt 0 ]]; then
        warn "Działa inny program do tapet: ${running[*]}. hyprshell sam rysuje tapetę –"
        warn "zatrzymaj go (np. pkill ${running[0]}) i usuń z autostartu, aby uniknąć podwójnej tapety."
    fi
    if pkg_installed mako-notifier || pkg_installed dunst; then
        warn "Zainstalowany mako-notifier/dunst może zostać aktywowany przez D-Bus przed hyprshell."
        warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo apt remove mako-notifier dunst"
    fi
}

# ----------------------------------------------------------------- summary --
print_summary() {
    step "Gotowe!"
    local s
    for s in "${SUMMARY[@]}"; do ok "$s"; done
    printf '\n%sNastępne kroki:%s\n' "$C_BOLD" "$C_RESET"
    if [[ $DO_HYPR_CONFIG == 0 ]]; then
        printf '  1. Dołącz skróty i autostart do konfiguracji Hyprlanda:\n'
        printf '       hyprland.conf:  %ssource = %s/hyprshell.conf%s\n' "$C_CYAN" "$HS_HYPR_DIR" "$C_RESET"
        printf '       hyprland.lua:   %srequire("hyprshell")%s\n' "$C_CYAN" "$C_RESET"
        printf '     (albo uruchom: ./install.sh --no-deps --hypr-config)\n'
    else
        printf '  1. Konfiguracja Hyprlanda zaktualizowana.\n'
    fi
    printf '  2. Zaloguj się do sesji Hyprland (albo w działającej sesji: %sqs -c hyprshell -n -d%s).\n' "$C_CYAN" "$C_RESET"
    printf '  3. SUPER+D – launcher, SUPER+Escape – menu zasilania, SUPER+T – motywy, SUPER+W – tapety,\n'
    printf '     SUPER+/ (lub SUPER+F1) – ściąga ze wszystkimi skrótami.\n'
    printf '  4. Własne motywy (JSON): %s~/.config/hyprshell/themes/%s, czcionki: %s/common/Theme.qml\n' "$C_CYAN" "$C_RESET" "$HS_CONFIG_DST"
    printf '\n  Logi: %sqs log -c hyprshell%s   Odinstalowanie: %s./uninstall.sh%s\n' \
        "$C_CYAN" "$C_RESET" "$C_CYAN" "$C_RESET"
}

# -------------------------------------------------------------------- main --
main() {
    printf '%s%s hyprshell – instalator %s\n' "$C_BOLD" "$C_MAGENTA" "$C_RESET"
    if [[ $DO_DEPS == 1 ]]; then
        check_os
        command -v sudo >/dev/null || die "Brak sudo."
        install_deps
        case "$QS_METHOD" in
            source) build_quickshell ;;
            apt) summary "Quickshell z apt: $(pkg_candidate quickshell)" ;;
        esac
    else
        info "--no-deps: pomijam apt, budowanie Quickshell i czcionki."
    fi
    if [[ $DO_FONTS == 1 ]]; then install_fonts; fi
    install_config
    install_wallpapers
    if [[ $DO_HYPR_CONFIG == 1 ]]; then setup_hypr_config; fi
    check_wallpaper_autostart
    if command -v dpkg-query >/dev/null; then check_conflicts; fi
    command -v qs >/dev/null || warn "Nie znaleziono 'qs' w PATH – hyprshell nie wystartuje bez Quickshell."
    print_summary
}

main "$@"
