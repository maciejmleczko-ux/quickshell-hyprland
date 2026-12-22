#!/usr/bin/env bash
# luashell – instalator (Ubuntu, Debian, Arch, Fedora, openSUSE, Void – zob. scripts/distros.sh)
# https://github.com/maciejmleczko-ux/quickshell-hyprland
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "$SCRIPT_DIR/scripts/common.sh"
# shellcheck source=scripts/distros.sh
source "$SCRIPT_DIR/scripts/distros.sh"

# ----------------------------------------------------------------- defaults --
# Najnowszy tag Quickshell sprawdzony w chwili pisania (2026-12).
QS_REF_DEFAULT="v0.3.2"
QS_REPO="${LUASHELL_QS_REPO:-https://github.com/quickshell-mirror/quickshell.git}"
QS_PREFIX="${LUASHELL_PREFIX:-/usr/local}"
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
DO_CONFIG=1
DO_WALLPAPERS=1
FROM_SOURCE=0
FORCE=0
ASSUME_YES=0
DRY_RUN="${LUASHELL_DRY_RUN:-0}"
BAR_STYLE=""
THEME_ID=""
LOG_FILE=""
QS_REF="$QS_REF_DEFAULT"
HYPR_MODE=auto          # auto | yes | no   (--with-hyprland / --without-hyprland)
AUR_HELPER=""           # yay | paru        (--aur-helper)
USE_COPR=1              # 0 = --no-copr

# No arguments in an interactive terminal: start the TUI (scripts/tui.sh).
# Any option (e.g. --no-tui or --yes) keeps the classic, scriptable installer.
if [[ $# -eq 0 && -t 1 && -z "${LUASHELL_NO_TUI:-}" && -r "$SCRIPT_DIR/scripts/tui.sh" ]]; then
    exec bash "$SCRIPT_DIR/scripts/tui.sh"
fi

SUMMARY=()
summary() { SUMMARY+=("$*"); }

usage() {
    cat <<EOF
${C_BOLD}${HS_NAME} – instalator${C_RESET}

Użycie: ./install.sh [opcje]

  --help                    pokaż tę pomoc
  --no-deps                 tylko skopiuj konfigurację (bez pakietów, bez budowania, bez fontów)
  --no-build                nie instaluj/nie buduj Quickshell (zakłada, że 'qs' już jest)
  --rebuild                 zbuduj Quickshell ponownie, nawet jeśli 'qs' już istnieje
  --from-source             buduj ze źródeł nawet gdy dystrybucja ma pakiet 'quickshell'
  --quickshell-ref <ref>    tag/gałąź Quickshell do zbudowania
                            (domyślnie: ${QS_REF_DEFAULT}; 'latest' = najnowszy tag)
  --with-hyprland           zainstaluj też Hyprlanda, jeśli go brak (Fedora: z COPR)
  --without-hyprland        nigdy nie instaluj Hyprlanda (domyślnie: gdy go brak, a jest
                            w oficjalnym repozytorium – instaluj)
  --aur-helper <yay|paru>   Arch: helper AUR, gdy w repo nie ma pakietu quickshell
                            (domyślnie: wykryty yay/paru, bez helpera – build ze źródeł)
  --no-copr                 Fedora: nie włączaj repozytoriów COPR (Quickshell ze źródeł)
  --hypr-config             dopisz dołączenie ${HS_NAME} do hyprland.conf / hyprland.lua
                            (z kopią zapasową)
  --no-fonts                nie pobieraj JetBrainsMono Nerd Font
  --no-apt, --no-packages   pomiń menedżer pakietów i instalację Quickshell
                            (czcionki i konfiguracja – tak)
  --no-config               nie kopiuj konfiguracji powłoki ani luashell.conf/.lua
  --no-wallpapers           nie kopiuj domyślnych tapet do ~/Pictures/Wallpapers
  --bar-style <styl>        styl paska na start: island (wyspa) | flat (płaski)
                            (zapisywany w ~/.config/luashell/settings.json)
  --theme <id>              motyw startowy, np. tokyo-night (lista: config/themes/*.json)
  --log <plik>              dopisuj całe wyjście instalatora do pliku
  --dry-run                 symulacja: pokaż, co zostałoby zrobione, niczego nie zmieniaj
  --yes, -y                 tryb nieinteraktywny (odpowiada "tak" na pytania)
  --force                   pozwól na nieobsługiwaną dystrybucję / wersję
  --tui                     wymuś interaktywny instalator (TUI)
  --no-tui                  nie uruchamiaj TUI (domyślnie TUI startuje tylko bez opcji)

Bez żadnych opcji w terminalu uruchamia się interaktywny instalator (TUI).
Obsługiwane: Ubuntu 26.04/26.10 (pełne); Debian 13+/testing, Mint/Pop!_OS (baza Ubuntu 26.04+),
Arch i pochodne, Fedora, openSUSE Tumbleweed, Void (eksperymentalne); NixOS, Gentoo – instrukcja.

Zmienne środowiskowe:
  LUASHELL_QS_REPO      repozytorium git Quickshell (domyślnie: ${QS_REPO})
  LUASHELL_PREFIX       prefiks instalacji Quickshell (domyślnie: ${QS_PREFIX})
  LUASHELL_JOBS         liczba równoległych zadań kompilacji (domyślnie: nproc)
  LUASHELL_DRY_RUN      1 = jak --dry-run
  LUASHELL_SUDO         polecenie zamiast "sudo" (TUI: "sudo -n")
  LUASHELL_OS_RELEASE   inny plik os-release (testy, symulacja innej dystrybucji)
EOF
}

# -------------------------------------------------------------------- args --
ORIG_ARGS="$*"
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
        --no-apt|--no-packages) DO_DEPS=0; DO_BUILD=0 ;;
        --no-config) DO_CONFIG=0 ;;
        --no-wallpapers) DO_WALLPAPERS=0 ;;
        --dry-run) DRY_RUN=1 ;;
        --with-hyprland) HYPR_MODE=yes ;;
        --without-hyprland) HYPR_MODE=no ;;
        --no-copr) USE_COPR=0 ;;
        --no-tui) ;;
        --tui) exec bash "$SCRIPT_DIR/scripts/tui.sh" ;;
        --bar-style|--theme|--log|--aur-helper)
            [[ $# -ge 2 && -n "$2" ]] || die "$1 wymaga argumentu"
            case "$1" in
                --bar-style) BAR_STYLE="$2" ;;
                --theme) THEME_ID="$2" ;;
                --log) LOG_FILE="$2" ;;
                --aur-helper) AUR_HELPER="$2" ;;
            esac
            shift ;;
        --bar-style=*) BAR_STYLE="${1#*=}" ;;
        --theme=*) THEME_ID="${1#*=}" ;;
        --log=*) LOG_FILE="${1#*=}" ;;
        --aur-helper=*) AUR_HELPER="${1#*=}" ;;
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
[[ $EUID -ne 0 || $DRY_RUN == 1 || "${LUASHELL_TEST_ALLOW_ROOT:-}" == 1 ]] || die "Nie uruchamiaj jako root – skrypt sam wywoła sudo tam, gdzie trzeba."
[[ -f "$SCRIPT_DIR/config/shell.qml" ]] || die "Brak $SCRIPT_DIR/config/shell.qml – uruchom skrypt z katalogu repozytorium."
case "$BAR_STYLE" in
    ""|island|flat) ;;
    wyspa) BAR_STYLE=island ;;
    plaski|płaski) BAR_STYLE=flat ;;
    *) die "--bar-style: nieznany styl '$BAR_STYLE' (dozwolone: island, flat)" ;;
esac
case "$AUR_HELPER" in
    ""|yay|paru) ;;
    *) die "--aur-helper: nieznany helper '$AUR_HELPER' (dozwolone: yay, paru)" ;;
esac
if [[ -n "$THEME_ID" && ! -f "$SCRIPT_DIR/config/themes/$THEME_ID.json" ]]; then
    die "--theme: nie ma motywu '$THEME_ID' (dostępne: $(find "$SCRIPT_DIR/config/themes" -maxdepth 1 -name '*.json' -printf '%f\n' | sed 's/\.json$//' | sort | tr '\n' ' '))"
fi
if [[ -n "$LOG_FILE" ]]; then
    mkdir -p "$(dirname -- "$LOG_FILE")"
    printf '\n=== %s install.sh %s (%s) ===\n' "$HS_NAME" "$(date '+%F %T')" "$ORIG_ARGS" >>"$LOG_FILE"
    exec > >(tee -a "$LOG_FILE") 2>&1
fi

# Compatibility names used below (OS_* = the detected os-release values).
OS_ID=unknown OS_VERSION='' OS_CODENAME='' OS_NAME=unknown
detect_os() {
    distro_detect ""
    distro_packages
    OS_ID="$DISTRO_ID" OS_VERSION="$DISTRO_VERSION" OS_CODENAME="$DISTRO_CODENAME" OS_NAME="$DISTRO_NAME"
    distro_pm_label; PM_LABEL="$REPLY"
}
PM_LABEL="apt"

distro_line() {
    if [[ -n "$OS_CODENAME" && "$OS_NAME" != *"$OS_CODENAME"* ]]; then
        info "System: $OS_NAME ($OS_CODENAME)"
    else
        info "System: $OS_NAME"
    fi
    info "Rodzina: $DISTRO_FAMILY${DISTRO_BASE:+ (baza: $DISTRO_BASE ${DISTRO_BASE_VER})} · menedżer pakietów: ${DISTRO_PM:-brak} · wsparcie: $DISTRO_SUPPORT_LABEL"
}

# Ubuntu version checks (Ubuntu itself and derivatives through UBUNTU_CODENAME).
check_ubuntu_version() {
    local v="$1" who="$2"
    case "$v" in
        24.04)
            err "$who 24.04 LTS nie jest obsługiwane:"
            err "  • Qt w repozytoriach to 6.4.2, a Quickshell wymaga Qt >= $QT_MIN,"
            err "  • Hyprland nie jest spakowany dla 24.04 (noble)."
            err "Zalecane: aktualizacja do Ubuntu 26.04 LTS (Qt 6.10, Hyprland 0.53 w universe)."
            [[ $FORCE == 1 ]] || exit 1
            warn "--force: kontynuuję mimo to (budowa Quickshell prawie na pewno się nie uda)." ;;
        24.10)
            err "$who 24.10 nie jest obsługiwane: wydanie bez wsparcia (EOL), a wayland-protocols"
            err "w repozytorium to 1.36 – Quickshell wymaga >= $WLPROTO_MIN."
            [[ $FORCE == 1 ]] || exit 1
            warn "--force: kontynuuję mimo to." ;;
        25.04|25.10)
            warn "$who $v nie jest już wspierane przez Canonical (EOL) – instaluję,"
            warn "ale rozważ aktualizację do 26.04 LTS. Hyprland w repo to 0.41.2, brak pakietu hyprlock." ;;
        26.04|26.10) ok "Obsługiwana wersja Ubuntu ($v)." ;;
        *)
            if [[ "${v%%.*}" =~ ^[0-9]+$ && "${v%%.*}" -gt 26 ]]; then
                warn "$who $v nie było testowane – próbuję (nowsze wydania zwykle działają)."
            else
                err "$who ${v:-?} nie jest obsługiwane."
                [[ $FORCE == 1 ]] || exit 1
            fi ;;
    esac
}

# NixOS / Gentoo: no automatic package installation – print what to do and stop.
manual_distro_exit() {
    warn "$OS_NAME: instalator nie instaluje pakietów na tej dystrybucji."
    printf '\n'
    distro_manual_instructions
    printf '\n'
    info "Konfigurację powłoki skopiujesz bez pakietów: ./install.sh --no-deps"
    exit 0
}

check_os() {
    step "Sprawdzanie systemu"
    detect_os
    distro_line
    case "$DISTRO_FAMILY" in
        debian)
            if [[ "$OS_ID" == ubuntu ]]; then
                check_ubuntu_version "$OS_VERSION" "Ubuntu"
            elif [[ $DISTRO_BASE == ubuntu ]]; then
                warn "$OS_NAME to pochodna Ubuntu ${DISTRO_BASE_VER:-?} – wsparcie eksperymentalne (nietestowane)."
                check_ubuntu_version "$DISTRO_BASE_VER" "Baza Ubuntu"
            else
                case "$DISTRO_BASE_VER" in
                    13)
                        warn "Debian 13 (trixie): quickshell i hyprland tylko z trixie-backports – eksperymentalne."
                        if command -v apt-cache >/dev/null && ! apt-cache policy 2>/dev/null | grep -q 'trixie-backports'; then
                            err "Repozytorium trixie-backports nie jest włączone. Dodaj je, np.:"
                            err "  echo 'deb http://deb.debian.org/debian trixie-backports main' | sudo tee /etc/apt/sources.list.d/backports.list"
                            err "  sudo apt update"
                            [[ $FORCE == 1 ]] || exit 1
                        fi ;;
                    14) warn "Debian testing/sid – wsparcie eksperymentalne (nietestowane)." ;;
                    *)
                        err "Debian ${DISTRO_BASE_VER:-?} nie jest obsługiwany (Qt < $QT_MIN, brak Hyprlanda) – wymagany Debian 13 + backports albo testing."
                        [[ $FORCE == 1 ]] || exit 1 ;;
                esac
            fi ;;
        arch) warn "$OS_NAME: wsparcie eksperymentalne (nietestowane na sprzęcie). Instalacja pakietów robi pełne 'pacman -Syu'." ;;
        fedora)
            if [[ $DISTRO_SUPPORT == none ]]; then
                err "$DISTRO_NOTE"
                [[ $FORCE == 1 ]] || exit 1
            fi
            warn "$OS_NAME: wsparcie eksperymentalne (nietestowane na sprzęcie)." ;;
        suse)
            if [[ $DISTRO_SUPPORT == none ]]; then
                err "$OS_NAME nie jest obsługiwany: Hyprland nie jest dostępny dla Leap (za stare biblioteki)."
                err "Użyj openSUSE Tumbleweed albo Slowroll."
                [[ $FORCE == 1 ]] || exit 1
            fi
            warn "$OS_NAME: wsparcie eksperymentalne (nietestowane na sprzęcie)." ;;
        void) warn "Void Linux: wsparcie eksperymentalne; Hyprland nie jest w oficjalnych repozytoriach." ;;
        nixos|gentoo) manual_distro_exit ;;
        *)
            err "Nieznana dystrybucja: $OS_NAME (ID=$OS_ID${DISTRO_LIKE:+, ID_LIKE=$DISTRO_LIKE})."
            if [[ $FORCE != 1 ]]; then
                err "Obsługiwane: Ubuntu, Debian, Mint, Pop!_OS, Arch (+ pochodne), Fedora, openSUSE, Void."
                err "Uruchom z --force, aby spróbować zbudować Quickshell ze źródeł (zależności instalujesz sam),"
                err "albo zainstaluj Quickshell samodzielnie i użyj: ./install.sh --no-deps"
                exit 1
            fi
            warn "--force: nieznana dystrybucja – nie zainstaluję pakietów. Do budowy Quickshell potrzebujesz:"
            distro_generic_needs >&2 ;;
    esac
    if [[ -n "$DISTRO_PM" ]] && ! pm_present; then
        die "Brak menedżera pakietów $PM_LABEL (wykryto rodzinę $DISTRO_FAMILY)."
    fi
}

# --------------------------------------------------------- package manager --
# The TUI sets LUASHELL_SUDO="sudo -n": it asks for the password itself beforehand, and a
# background job must fail instead of waiting for a password prompt it cannot show.
SUDO="${LUASHELL_SUDO:-sudo}"
pm_updated=0
pm_update() {
    [[ $pm_updated == 0 ]] || return 0
    pm_updated=1
    distro_pm_cmd update
    [[ ${#PM_CMD[@]} -gt 0 ]] || return 0
    if [[ $DISTRO_PM == apt ]]; then info "sudo apt-get update"; else info "sudo ${PM_CMD[*]}"; fi
    $SUDO "${PM_CMD[@]}"
}
# Old names (used by the Ubuntu path and check_conflicts).
apt_update() { pm_update; }
pkg_available() { pm_available "$1"; }
pkg_candidate() { pm_candidate "$1"; }
pkg_installed() { pm_installed "$1"; }

# pm_install_pkgs [--target] pkg…  – installs the missing ones after one confirmation.
pm_install_pkgs() {
    local mode=install
    if [[ "${1:-}" == --target ]]; then mode=install-target; shift; fi
    local missing=() p
    for p in "$@"; do pm_installed "$p" || missing+=("$p"); done
    if [[ ${#missing[@]} -eq 0 ]]; then ok "Wszystkie pakiety już zainstalowane."; return; fi
    info "Do zainstalowania (${#missing[@]}): ${missing[*]}"
    local q="Zainstalować te pakiety przez $PM_LABEL?"
    [[ $DISTRO_PM == pacman ]] && q="Zainstalować te pakiety (pacman -Syu: także aktualizacja systemu)?"
    confirm "$q" y || die "Przerwano."
    distro_pm_cmd "$mode"
    if ! $SUDO "${PM_CMD[@]}" "${missing[@]}"; then
        err "$PM_LABEL nie zainstalował pakietów: ${missing[*]}"
        die "Popraw błąd menedżera pakietów powyżej (np. konflikt z PPA, zablokowany apt) i uruchom instalator ponownie."
    fi
    summary "$PM_LABEL: zainstalowano ${#missing[@]} pakietów"
}
apt_install() { pm_install_pkgs "$@"; }

# Required packages must exist; optional ones are silently skipped.
REQ_PKGS=() OPT_PKGS=() TARGET_PKGS=()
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
        case "$DISTRO_FAMILY" in
            debian)
                if [[ $DISTRO_BASE == ubuntu ]]; then
                    err "Upewnij się, że repozytorium 'universe' jest włączone: sudo add-apt-repository universe"
                else
                    err "Sprawdź, czy włączone są sekcje 'main contrib' (Debian 13: także trixie-backports)."
                fi ;;
            arch) err "Odśwież bazy pakietów: sudo pacman -Syu" ;;
            *) err "Nazwy pakietów dla $OS_NAME nie były testowane – zgłoś problem (scripts/distros.sh)." ;;
        esac
        exit 1
    fi
    RESOLVED_PKGS=("${out[@]}")
}

# Decides how Quickshell is obtained: none | pkg | copr | aur | source
# ("apt" is kept as an alias of "pkg" for the Ubuntu path.)
QS_METHOD=none
QS_AUR_HELPER=""
find_aur_helper() {
    QS_AUR_HELPER=""
    if [[ -n "$AUR_HELPER" ]]; then
        command -v "$AUR_HELPER" >/dev/null && QS_AUR_HELPER="$AUR_HELPER"
        [[ -n "$QS_AUR_HELPER" ]] || warn "--aur-helper $AUR_HELPER: nie znaleziono polecenia '$AUR_HELPER'."
        return 0
    fi
    local h
    for h in yay paru; do command -v "$h" >/dev/null && { QS_AUR_HELPER="$h"; return 0; }; done
    return 0
}

# qs_ver_of BIN – Quickshell version of a binary ("Quickshell 0.3.2 (revision …)" /
# "quickshell 0.2.1, revision …"), "" if unknown.
qs_ver_of() { "$1" --version 2>&1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true; }
# Version of the qs in PATH, "" if none/unknown.
installed_qs_ver() { command -v qs >/dev/null || return 0; qs_ver_of qs; }

# Full path of a usable Quickshell (>= QS_PKG_MIN): the one this installer builds into
# QS_PREFIX first, else the qs in PATH. Empty if none. An older qs (e.g. 0.2.x lacks
# Region.radius) can't load the config.
luashell_qs_bin() {
    local b="$QS_PREFIX/bin/qs" v=""
    if [[ -x "$b" ]]; then
        v="$(qs_ver_of "$b")"
        if [[ -n "$v" ]] && ver_ge "$v" "$QS_PKG_MIN"; then printf '%s' "$b"; return; fi
    fi
    if command -v qs >/dev/null; then
        v="$(installed_qs_ver)"
        if [[ -n "$v" ]] && ver_ge "$v" "$QS_PKG_MIN"; then command -v qs; fi
    fi
}
qs_installed_ok() { [[ -n "$(luashell_qs_bin)" ]]; }

decide_quickshell_method() {
    if [[ $DO_BUILD == 0 ]]; then QS_METHOD=none; return; fi
    if qs_installed_ok && [[ $DO_REBUILD == 0 ]]; then
        ok "Quickshell już zainstalowany: $(luashell_qs_bin) ($(qs_ver_of "$(luashell_qs_bin)"))"
        info "Użyj --rebuild, aby zbudować ponownie."
        QS_METHOD=none; return
    fi
    if command -v qs >/dev/null && ! qs_installed_ok; then
        warn "Zainstalowany Quickshell ($(command -v qs), wersja $(installed_qs_ver || true)) jest za stary – $HS_NAME wymaga >= $QS_PKG_MIN. Instaluję nowszy obok (starego nie ruszam)."
    fi
    if [[ -z "$DISTRO_PM" ]]; then QS_METHOD=source; return; fi
    if [[ $FROM_SOURCE == 1 ]]; then QS_METHOD=source; return; fi
    local cand=""
    cand="$(pkg_candidate quickshell)"
    if [[ -n "$cand" ]] && ver_ge "$(upstream_ver "$cand")" "$QS_PKG_MIN"; then
        case "$DISTRO_FAMILY" in
            debian) info "$( [[ $DISTRO_BASE == ubuntu && $OS_ID == ubuntu ]] && echo Ubuntu || echo "$OS_NAME") ma pakiet quickshell ($cand) – instaluję z apt (--from-source, aby budować)." ;;
            *) info "Repozytorium ma pakiet quickshell ($cand) – instaluję przez $PM_LABEL (--from-source, aby budować)." ;;
        esac
        QS_METHOD=pkg; return
    fi
    [[ -z "$cand" ]] || info "Pakiet quickshell w repozytorium jest za stary ($cand < $QS_PKG_MIN) – pomijam go."
    case "$DISTRO_FAMILY" in
        arch)
            find_aur_helper
            if [[ -n "$QS_AUR_HELPER" ]]; then
                info "Brak quickshell w repozytoriach – użyję AUR ($QS_AUR_HELPER -S quickshell)."
                QS_METHOD=aur; return
            fi
            info "Brak quickshell w repozytoriach i brak helpera AUR (yay/paru) – buduję ze źródeł." ;;
        fedora)
            if [[ $USE_COPR == 1 ]]; then QS_METHOD=copr; return; fi
            info "--no-copr: Quickshell zostanie zbudowany ze źródeł." ;;
    esac
    QS_METHOD=source
}

check_build_versions() {
    local qt wp
    [[ -n "$DISTRO_PM" ]] || return 0
    qt="$(upstream_ver "$(pkg_candidate "$QT_DEV_PKG")")"
    wp="$(upstream_ver "$(pkg_candidate "$WLPROTO_PKG")")"
    info "Qt w repozytorium: ${qt:-brak}, wayland-protocols: ${wp:-brak}"
    if [[ -z "$qt" ]] || ! ver_ge "$qt" "$QT_MIN"; then
        if [[ $DISTRO_BASE == ubuntu ]]; then
            err "Quickshell wymaga Qt >= $QT_MIN, a repozytorium ma ${qt:-brak}. Zaktualizuj Ubuntu (zalecane 26.04 LTS)."
        else
            err "Quickshell wymaga Qt >= $QT_MIN, a repozytorium ma ${qt:-brak}."
        fi
        [[ $FORCE == 1 ]] || exit 1
    fi
    if [[ -z "$wp" ]] || ! ver_ge "$wp" "$WLPROTO_MIN"; then
        err "Quickshell wymaga wayland-protocols >= $WLPROTO_MIN, a repozytorium ma ${wp:-brak}."
        [[ $FORCE == 1 ]] || exit 1
    fi
}

# Enable a Fedora COPR repository (asks first). Returns 1 when declined.
enable_copr() {
    local repo="$1" why="$2"
    if dnf copr list 2>/dev/null | grep -qi "${repo}"; then
        ok "COPR $repo już włączone."; return 0
    fi
    warn "$why wymaga repozytorium COPR $repo (społecznościowe, nieoficjalne)."
    confirm "Włączyć COPR $repo?" y || return 1
    if ! dnf copr --help >/dev/null 2>&1; then
        info "sudo dnf install -y 'dnf-command(copr)'"
        $SUDO dnf install -y 'dnf-command(copr)'
    fi
    info "sudo dnf copr enable -y $repo"
    $SUDO dnf copr enable -y "$repo"
    summary "Włączono COPR $repo"
}

# Hyprland: install it when missing? Adds the package(s) to REQ_PKGS / TARGET_PKGS.
plan_hyprland() {
    if command -v Hyprland >/dev/null || command -v hyprland >/dev/null; then return 0; fi
    [[ $HYPR_MODE != no ]] || { info "--without-hyprland: nie instaluję Hyprlanda."; return 0; }
    case "$DISTRO_FAMILY" in
        fedora)
            if [[ $HYPR_MODE == yes && $USE_COPR == 1 ]] && enable_copr "$HYPR_COPR" "Hyprland"; then
                add_req hyprland; return 0
            fi
            warn "Hyprland nie jest zainstalowany, a Fedora nie ma go w oficjalnych repozytoriach."
            distro_manual_instructions >&2
            return 0 ;;
        void)
            warn "Hyprland nie jest zainstalowany i nie ma go w repozytoriach Void Linux."
            distro_manual_instructions >&2
            return 0 ;;
    esac
    if [[ -n "$DISTRO_APT_TARGET" ]]; then
        if pkg_available hyprland; then
            TARGET_PKGS+=(hyprland)
            info "Hyprland nie jest zainstalowany – dodaję pakiet hyprland z $DISTRO_APT_TARGET ($(pkg_candidate hyprland))."
            return 0
        fi
    elif pkg_available hyprland; then
        add_req hyprland
        info "Hyprland nie jest zainstalowany – dodaję pakiet hyprland ($(pkg_candidate hyprland))."
        return 0
    fi
    warn "Hyprland nie jest zainstalowany i nie ma go w repozytoriach tego wydania."
    warn "Zainstaluj go samodzielnie (patrz https://wiki.hypr.land/Getting-Started/Installation/)."
}

install_deps() {
    step "Zależności systemowe ($PM_LABEL)"
    if [[ -z "$DISTRO_PM" ]]; then
        warn "Pomijam instalację pakietów (nieznany menedżer pakietów) – zainstaluj zależności sam."
        decide_quickshell_method
        return 0
    fi
    pm_update
    decide_quickshell_method
    REQ_PKGS=("${RUNTIME_PKGS[@]}")
    OPT_PKGS=("${RUNTIME_OPT_PKGS[@]}")
    TARGET_PKGS=()
    plan_hyprland
    case "$QS_METHOD" in
        pkg)
            if [[ -n "$DISTRO_APT_TARGET" ]]; then TARGET_PKGS+=(quickshell); else add_req quickshell; fi ;;
        copr)
            if enable_copr "$QS_COPR" "Quickshell"; then
                pm_updated=0; pm_update
                add_req quickshell
            else
                info "Bez COPR – buduję Quickshell ze źródeł."
                QS_METHOD=source
            fi ;;
    esac
    if [[ $QS_METHOD == source ]]; then
        check_build_versions
        add_req "${BUILD_PKGS[@]}"
        add_opt "${BUILD_OPT_PKGS[@]}"
    fi
    resolve_pkgs
    pm_install_pkgs "${RESOLVED_PKGS[@]}"
    if [[ ${#TARGET_PKGS[@]} -gt 0 ]]; then
        info "Z $DISTRO_APT_TARGET: ${TARGET_PKGS[*]}"
        pm_install_pkgs --target "${TARGET_PKGS[@]}"
    fi
}

install_quickshell_aur() {
    step "Quickshell z AUR ($QS_AUR_HELPER)"
    info "$QS_AUR_HELPER -S --needed --noconfirm quickshell"
    confirm "Zbudować i zainstalować quickshell z AUR przez $QS_AUR_HELPER?" y || die "Przerwano."
    "$QS_AUR_HELPER" -S --needed --noconfirm quickshell
    hash -r
    command -v qs >/dev/null || die "Po instalacji z AUR nie znaleziono 'qs' w PATH."
    summary "Quickshell z AUR ($QS_AUR_HELPER)"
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
        "-DDISTRIBUTOR=$HS_NAME install.sh ($OS_NAME, source build)"
    )
    # cpptrace (crash handler) is not packaged everywhere (Ubuntu: only 26.10+).
    if [[ -n "$CPPTRACE_PKG" ]] && pkg_installed "$CPPTRACE_PKG"; then
        info "$CPPTRACE_PKG dostępny – crash handler włączony."
    else
        info "Brak ${CPPTRACE_PKG:-cpptrace} w repozytorium – buduję z -DCRASH_HANDLER=OFF."
        flags+=(-DCRASH_HANDLER=OFF)
    fi

    local build_dir="$QS_SRC_DIR/build" jobs="${LUASHELL_JOBS:-$(nproc)}"
    # Build with the distro's toolchain: a cmake from Nix (~/.nix-profile) or Homebrew earlier in
    # PATH skips /usr when searching, so Qt's OpenGL/Wayland dev files "can't be found".
    local -a benv=()
    if [[ -n "$DISTRO_PM" && $DISTRO_PM != nix ]]; then
        local c; c="$(command -v cmake 2>/dev/null || true)"
        case "$c" in
            /usr/bin/*|/bin/*|/usr/local/bin/*|"") ;;
            *) warn "W PATH jest cmake spoza systemu ($c) – do budowania Quickshell używam systemowego." ;;
        esac
        benv=(env -u CMAKE_PREFIX_PATH -u CMAKE_INCLUDE_PATH -u CMAKE_LIBRARY_PATH -u CMAKE_PROGRAM_PATH
              -u PKG_CONFIG_PATH -u PKG_CONFIG_LIBDIR -u CC -u CXX
              PATH="/usr/bin:/usr/sbin:/bin:/sbin:/usr/local/bin:/usr/local/sbin")
        [[ -x /usr/bin/cmake || -x /bin/cmake ]] || die "Brak systemowego cmake – zainstaluj go: ${PM_LABEL:-menedżer pakietów} (pakiet cmake)."
    fi
    # A build dir from a different ref may carry stale options; reconfigure cleanly.
    # --rebuild starts from an empty build dir (no cached find_package results).
    if [[ $DO_REBUILD == 1 ]]; then rm -rf "$build_dir"; else rm -f "$build_dir/CMakeCache.txt"; fi
    if ! "${benv[@]}" cmake -S "$QS_SRC_DIR" -B "$build_dir" "${flags[@]}"; then
        err "CMake nie skonfigurował Quickshell – zwykle brakuje pakietu deweloperskiego (komunikat 'Could NOT find …' powyżej)."
        [[ $DISTRO_FAMILY == debian ]] && err "Na Ubuntu/Debianie sprawdź: sudo apt install ${BUILD_PKGS[*]}"
        die "Doinstaluj brakujące pakiety i uruchom: ./install.sh --yes --rebuild"
    fi
    info "Kompilacja ($jobs wątków, może potrwać kilka–kilkanaście minut)…"
    "${benv[@]}" cmake --build "$build_dir" -j "$jobs" || die "Kompilacja Quickshell nie powiodła się – szczegóły w logu powyżej${LOG_FILE:+ i w $LOG_FILE}."
    info "sudo cmake --install"
    $SUDO "${benv[@]}" cmake --install "$build_dir"
    if [[ -f "$build_dir/install_manifest.txt" ]]; then
        cp -f "$build_dir/install_manifest.txt" "$HS_MANIFEST"
        # The 'qs' symlink is created by an install(CODE) step and is not in the manifest.
        printf '%s\n' "$QS_PREFIX/bin/qs" >>"$HS_MANIFEST"
        printf '%s\n' "$QS_REF" >"$HS_STATE_DIR/quickshell-ref"
    fi
    hash -r
    [[ -x "$QS_PREFIX/bin/qs" ]] || die "Po instalacji nie znaleziono $QS_PREFIX/bin/qs."
    if [[ "$(command -v qs)" != "$QS_PREFIX/bin/qs" ]]; then
        warn "W PATH pierwsze jest inne 'qs': $(command -v qs) ($(installed_qs_ver || true)). luashell.conf/.lua uruchamiają $QS_PREFIX/bin/qs pełną ścieżką."
        warn "Ręcznie uruchamiaj: $QS_PREFIX/bin/qs -c $HS_NAME. Tamtego 'qs' nie musisz usuwać."
    fi
    ok "Quickshell zainstalowany: $("$QS_PREFIX/bin/qs" --version 2>&1 | head -n1 || echo "$QS_REF")"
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
# install_tree <src> <dst> <label> [name excluded from the comparison]
install_tree() {
    local src="$1" dst="$2" label="$3" bak
    local -a dx=()
    [[ -z "${4:-}" ]] || dx=(-x "$4")
    if [[ -e "$dst" || -L "$dst" ]]; then
        if diff -rq "${dx[@]}" "$src" "$dst" >/dev/null 2>&1; then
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

# copy_hypr_file src dst label – installs a hypr file with the qs path filled in.
copy_hypr_file() {
    local src="$1" dst="$2" label="$3" bin tmp
    bin="$(luashell_qs_bin)"
    if [[ -z "$bin" ]]; then install_tree "$src" "$dst" "$label"; return; fi
    tmp="$(mktemp)"
    sed -e "s#^\$qs = qs\$#\$qs = $bin#" -e "s#^local qs = \"qs\"\$#local qs = \"$bin\"#" "$src" >"$tmp"
    chmod 644 "$tmp"
    install_tree "$tmp" "$dst" "$label"
    rm -f -- "$tmp"
    [[ "$(command -v qs 2>/dev/null)" == "$bin" ]] || info "$label uruchamia Quickshell z $bin (inne 'qs' w PATH: $(command -v qs 2>/dev/null || echo brak))."
}

# Installed Hyprland version (e.g. 0.53.3), empty when unknown.
hypr_version() {
    local v=""
    if command -v Hyprland >/dev/null; then
        v="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)"
    fi
    if [[ -z "$v" ]] && command -v dpkg-query >/dev/null; then
        v="$(upstream_ver "$(dpkg-query -W -f='${Version}' hyprland 2>/dev/null || true)")"
    fi
    printf '%s' "$v"
}

# luashell.conf uses the layer rule syntax of Hyprland 0.53+ ("v3"). For older versions
# print a copy with the v3 line commented out and the legacy lines enabled.
legacy_layerrules() {
    sed -e 's/^layerrule = match:namespace /# &/' \
        -e 's/^# \(layerrule = \(blur\|ignorealpha [0-9.]*\|noanim\), \)/\1/' "$1"
}

install_config() {
    step "Konfiguracja luashell"
    # VERSION (repo root) lives next to shell.qml in the installed copy – excluded from the
    # comparison, copied right after.
    install_tree "$SCRIPT_DIR/config" "$HS_CONFIG_DST" "Konfiguracja Quickshell" VERSION
    if [[ -f "$SCRIPT_DIR/VERSION" ]]; then
        cp -f -- "$SCRIPT_DIR/VERSION" "$HS_CONFIG_DST/VERSION"
        ok "Wersja $HS_NAME: $(head -n1 "$SCRIPT_DIR/VERSION") → $HS_CONFIG_DST/VERSION"
    fi
    local conf_src="$SCRIPT_DIR/hypr/luashell.conf" hv tmp=""
    hv="$(hypr_version)"
    if [[ -n "$hv" ]] && ! ver_ge "$hv" "0.53"; then
        tmp="$(mktemp)"
        legacy_layerrules "$conf_src" > "$tmp"
        chmod 644 "$tmp"
        conf_src="$tmp"
        info "Hyprland $hv < 0.53 – reguły warstw (rozmycie paneli) w starej składni."
    fi
    copy_hypr_file "$conf_src" "$HS_HYPR_DIR/luashell.conf" "luashell.conf"
    [[ -n "$tmp" ]] && rm -f -- "$tmp"
    copy_hypr_file "$SCRIPT_DIR/hypr/luashell.lua" "$HS_HYPR_DIR/luashell.lua" "luashell.lua"
    # Managed by the settings panel (sourced by luashell.conf) – created empty, never overwritten.
    if [[ ! -e "$HS_HYPR_SETTINGS_CONF" ]]; then
        : >"$HS_HYPR_SETTINGS_CONF"
        ok "Utworzono pusty $HS_HYPR_SETTINGS_CONF (ustawienia z panelu)"
    else
        ok "$(basename -- "$HS_HYPR_SETTINGS_CONF") już istnieje – bez zmian"
    fi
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

# hypr_append <file> <line> [regex of an equivalent line already there]
hypr_append() {
    local file="$1" line="$2" re="${3:-}" bak
    if grep -qF -- "$line" "$file" || { [[ -n "$re" ]] && grep -qE -- "$re" "$file"; }; then
        ok "$(basename -- "$file") już dołącza luashell."
        return
    fi
    bak="${file}.bak-$(timestamp)"
    cp -a -- "$file" "$bak"
    printf '\n%s\n%s\n' "$LUASHELL_MARKER" "$line" >>"$file"
    ok "Dopisano do $file: $line"
    info "Kopia zapasowa: $bak"
    summary "Hyprland: dołączono luashell w $file (kopia: $bak)"
}

setup_hypr_config() {
    step "Integracja z konfiguracją Hyprlanda"
    local lua="$HS_HYPR_DIR/hyprland.lua" conf="$HS_HYPR_DIR/hyprland.conf"
    if [[ -f "$lua" ]]; then
        hypr_append "$lua" 'require("luashell")' '^[[:space:]]*require[[:space:]]*\(?[[:space:]]*["'"'"']luashell["'"'"']'
        conf="$lua"
    elif [[ -f "$conf" ]]; then
        hypr_append "$conf" "source = $HS_HYPR_DIR/luashell.conf" '^[[:space:]]*source[[:space:]]*=.*/luashell\.conf[[:space:]]*$'
    else
        warn "Nie znaleziono $lua ani $conf."
        warn "Uruchom raz Hyprlanda (wygeneruje domyślny config) i ponów: ./install.sh --no-deps --hypr-config"
        return
    fi
    if grep -Eq '^[^#]*(exec(-once)?|exec_cmd).*\b(mako|dunst|swaync|waybar)\b' "$conf"; then
        warn "Twój $(basename -- "$conf") uruchamia mako/dunst/swaync/waybar – wyłącz je ręcznie,"
        warn "luashell sam jest paskiem i demonem powiadomień."
    fi
}

# Warn about wallpaper daemons started from the Hyprland config (both .conf and .lua).
check_wallpaper_autostart() {
    local f
    for f in "$HS_HYPR_DIR/hyprland.conf" "$HS_HYPR_DIR/hyprland.lua"; do
        [[ -f "$f" ]] || continue
        if grep -Eq '^[^#-]*(exec(-once)?|exec_cmd).*\b(hyprpaper|swww-daemon|swww init|swaybg)\b' "$f"; then
            warn "Twój $(basename -- "$f") uruchamia hyprpaper/swww/swaybg – usuń to z autostartu,"
            warn "luashell sam rysuje tapetę (inaczej będą dwie warstwy tapety)."
        fi
    done
}

check_conflicts() {
    local d running=()
    for d in mako dunst swaync; do
        pgrep -x "$d" >/dev/null 2>&1 && running+=("$d")
    done
    if [[ ${#running[@]} -gt 0 ]]; then
        warn "Działa inny demon powiadomień: ${running[*]}. luashell nie przejmie powiadomień,"
        warn "dopóki go nie zatrzymasz (np. pkill ${running[0]}) i nie usuniesz z autostartu."
    fi
    running=()
    for d in hyprpaper swww-daemon swaybg; do
        pgrep -x "$d" >/dev/null 2>&1 && running+=("$d")
    done
    if [[ ${#running[@]} -gt 0 ]]; then
        warn "Działa inny program do tapet: ${running[*]}. luashell sam rysuje tapetę –"
        warn "zatrzymaj go (np. pkill ${running[0]}) i usuń z autostartu, aby uniknąć podwójnej tapety."
    fi
    local p found=()
    if [[ -n "$DISTRO_PM" ]] && pm_present; then
        for p in "${NOTIFY_PKGS[@]}"; do pkg_installed "$p" && found+=("$p"); done
    fi
    if [[ ${#found[@]} -gt 0 ]]; then
        warn "Zainstalowany ${found[*]} może zostać aktywowany przez D-Bus przed $HS_NAME."
        case "$DISTRO_PM" in
            apt) warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo apt remove ${found[*]}" ;;
            pacman) warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo pacman -R ${found[*]}" ;;
            dnf) warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo dnf remove ${found[*]}" ;;
            zypper) warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo zypper remove ${found[*]}" ;;
            xbps) warn "Jeśli powiadomienia trafiają nie tam, gdzie trzeba: sudo xbps-remove ${found[*]}" ;;
        esac
    fi
}

# --------------------------------------------------------------- migration --
# Before 0.5.0 the project was called "hyprshell" (HS_OLD_NAME, scripts/common.sh). An install
# under that name is moved over to the new one: settings, state, cache, the Hyprland include,
# the settings-panel files (hypr/*-settings.*, kitty/foot includes, prompt) and the stored
# wallpaper paths. Everything that is rewritten is backed up first. Idempotent: nothing
# happens once no old paths are left. With --dry-run it only prints what it would do.
MIG_LOG=()
mig_note() {
    MIG_LOG+=("$*")
    if [[ $DRY_RUN == 1 ]]; then ok "[symulacja] $*"; else ok "$*"; fi
}

# Is there anything left from an install under the old name?
old_install_present() {
    local o="$HS_OLD_NAME" f
    for f in "$XDG_CONFIG_HOME/quickshell/$o" "$XDG_CONFIG_HOME/$o" "$XDG_STATE_HOME/$o" \
             "$XDG_CACHE_HOME/$o" "$HS_HYPR_DIR/$o.conf" "$HS_HYPR_DIR/$o.lua" \
             "$HS_HYPR_DIR/$o-settings.conf" "$HS_HYPR_DIR/$o-settings.lua" \
             "$XDG_CONFIG_HOME/kitty/$o.conf" "$XDG_CONFIG_HOME/foot/$o-colors.ini" \
             "$XDG_CONFIG_HOME/fish/conf.d/$o-prompt.fish"; do
        [[ -e "$f" || -L "$f" ]] && return 0
    done
    for f in "$HS_HYPR_DIR/hyprland.conf" "$HS_HYPR_DIR/hyprland.lua"; do
        [[ -f "$f" ]] && grep -qE "(^|[^a-z])$o([^a-z-]|-settings|$)" "$f" && return 0
    done
    return 1
}

# mig_move <old> <new>: rename. When <new> exists already: directories are merged (files
# missing in <new> are copied over), and the old one is kept as a timestamped backup.
mig_move() {
    local old="$1" new="$2" bak=""
    [[ -e "$old" || -L "$old" ]] || return 0
    if [[ -e "$new" || -L "$new" ]]; then
        if [[ -d "$old" && -d "$new" ]]; then
            if [[ $DRY_RUN != 1 ]]; then
                cp -a --update=none -- "$old/." "$new/" 2>/dev/null || cp -an -- "$old/." "$new/" 2>/dev/null || true
                bak="$(backup_path "$old")"
            fi
            mig_note "Scalono $old → $new${bak:+ (stary katalog: $bak)}"
        else
            [[ $DRY_RUN == 1 ]] || bak="$(backup_path "$old")"
            mig_note "$new już istnieje – $old odłożony${bak:+ jako $bak}"
        fi
        return 0
    fi
    if [[ $DRY_RUN != 1 ]]; then
        mkdir -p "$(dirname -- "$new")"
        mv -- "$old" "$new"
    fi
    mig_note "Przeniesiono $old → $new"
}

# mig_rewrite <file> <description> <sed arguments…>: edit in place when sed changes anything
# (a backup is kept for user files; generated files are rewritten without one).
mig_rewrite() {
    local file="$1" desc="$2" tmp bak=""
    shift 2
    [[ -f "$file" ]] || return 0
    tmp="$(mktemp)"
    sed "$@" -- "$file" >"$tmp" 2>/dev/null || { rm -f -- "$tmp"; return 0; }
    if cmp -s -- "$file" "$tmp"; then rm -f -- "$tmp"; return 0; fi
    if [[ $DRY_RUN == 1 ]]; then rm -f -- "$tmp"; mig_note "$desc: $file"; return 0; fi
    if [[ "${MIG_NO_BACKUP:-0}" != 1 ]]; then
        bak="${file}.bak-$(timestamp)"
        cp -a -- "$file" "$bak"
    fi
    cat -- "$tmp" >"$file"
    rm -f -- "$tmp"
    mig_note "$desc: $file${bak:+ (kopia: $bak)}"
}

# In a dry run nothing is moved, so later steps look at the old path.
mig_path() { if [[ $DRY_RUN == 1 && ! -e "$2" && -e "$1" ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }

migrate_old_install() {
    old_install_present || return 0
    local o="$HS_OLD_NAME" n="$HS_NAME" f p walls="" w
    step "Migracja: $o → $n"
    info "Znaleziono instalację pod starą nazwą projektu ($o, przed 0.5.0) – przenoszę ją."

    # A running old instance would lose its files under its feet.
    if [[ $DRY_RUN != 1 ]] && command -v qs >/dev/null && qs list -c "$o" >/dev/null 2>&1; then
        qs kill -c "$o" >/dev/null 2>&1 || true
        mig_note "Zatrzymano działającą instancję $o (uruchom nową: qs -c $n -n -d)"
    fi

    # Settings (settings.json, own themes, prompt), state (theme, wallpaper, notes, timers,
    # first-run flag, Quickshell build manifest) and cache.
    mig_move "$XDG_CONFIG_HOME/$o" "$XDG_CONFIG_HOME/$n"
    mig_move "$XDG_STATE_HOME/$o" "$XDG_STATE_HOME/$n"
    mig_move "$XDG_CACHE_HOME/$o" "$XDG_CACHE_HOME/$n"
    mig_move "$HS_HYPR_DIR/$o-settings.conf" "$HS_HYPR_DIR/$n-settings.conf"
    mig_move "$HS_HYPR_DIR/$o-settings.lua" "$HS_HYPR_DIR/$n-settings.lua"

    # Bundled wallpapers copied to ~/Pictures/Wallpapers under the old file names.
    for f in "$SCRIPT_DIR"/config/assets/wallpapers/"$n"-*.jpg; do
        [[ -f "$f" ]] || continue
        w="${f##*/"$n"-}"; w="${w%.jpg}"
        walls+="${walls:+\\|}$w"
        mig_move "$WALLPAPER_DIR/$o-$w.jpg" "$WALLPAPER_DIR/$n-$w.jpg"
    done

    # Paths stored in JSON: ~/.config/quickshell/<old>/…, ~/.config/<old>/…, <old>-aurora.jpg.
    local -a js=(-e "s#/$o/#/$n/#g")
    [[ -z "$walls" ]] || js+=(-e "s#/$o-\\($walls\\)\\.jpg#/$n-\\1.jpg#g")
    for p in "$(mig_path "$XDG_CONFIG_HOME/$o" "$XDG_CONFIG_HOME/$n")" \
             "$(mig_path "$XDG_STATE_HOME/$o" "$XDG_STATE_HOME/$n")"; do
        [[ -d "$p" ]] || continue
        while IFS= read -r -d '' f; do
            MIG_NO_BACKUP=1 mig_rewrite "$f" "Zaktualizowano ścieżki" "${js[@]}"
        done < <(find "$p" -maxdepth 2 -name '*.json' -type f -print0 2>/dev/null)
    done

    # Hyprland: source / require lines, the installer's marker, IPC calls and env variables.
    local marker_old marker_new
    marker_old="$(printf '%s' "$HS_OLD_MARKER" | sed 's/[][\.*^$#]/\\&/g')"
    marker_new="$(printf '%s' "$LUASHELL_MARKER" | sed 's/[\&#]/\\&/g')"
    mig_rewrite "$HS_HYPR_DIR/hyprland.conf" "Hyprland: $o → $n" \
        -e "s#^$marker_old\$#$marker_new#" \
        -e "s#^\\([[:space:]]*source[[:space:]]*=.*/\\)$o\\(\\.conf\\|-settings\\.conf\\)#\\1$n\\2#" \
        -e "s#qs -c $o\\b#qs -c $n#g" -e "s#HYPRSHELL_#LUASHELL_#g"
    mig_rewrite "$HS_HYPR_DIR/hyprland.lua" "Hyprland (Lua): $o → $n" \
        -e "s#^$marker_old\$#$marker_new#" \
        -e "s#require[[:space:]]*(\\?[[:space:]]*[\"']${o}[\"'][[:space:]]*)\\?#require(\"$n\")#g" \
        -e "s#/$o-settings\\.lua#/$n-settings.lua#g" \
        -e "s#qs -c $o\\b#qs -c $n#g" -e "s#HYPRSHELL_#LUASHELL_#g"
    # The old integration files: install_config puts the new ones next to them.
    for f in "$HS_HYPR_DIR/$o.conf" "$HS_HYPR_DIR/$o.lua"; do
        [[ -e "$f" ]] || continue
        if [[ $DRY_RUN == 1 ]]; then mig_note "Stary $f → kopia zapasowa (zastąpi go $n.${f##*.})"
        else mig_note "Stary $f → kopia zapasowa $(backup_path "$f")"
        fi
    done

    # Settings panel → Terminal: kitty / foot includes, prompt snippets, rc-file blocks.
    mig_move "$XDG_CONFIG_HOME/kitty/$o.conf" "$XDG_CONFIG_HOME/kitty/$n.conf"
    mig_move "$XDG_CONFIG_HOME/foot/$o-colors.ini" "$XDG_CONFIG_HOME/foot/$n-colors.ini"
    mig_move "$XDG_CONFIG_HOME/fish/conf.d/$o-prompt.fish" "$XDG_CONFIG_HOME/fish/conf.d/$n-prompt.fish"
    for f in "$(mig_path "$XDG_CONFIG_HOME/kitty/$o.conf" "$XDG_CONFIG_HOME/kitty/$n.conf")" \
             "$(mig_path "$XDG_CONFIG_HOME/foot/$o-colors.ini" "$XDG_CONFIG_HOME/foot/$n-colors.ini")" \
             "$(mig_path "$XDG_CONFIG_HOME/fish/conf.d/$o-prompt.fish" "$XDG_CONFIG_HOME/fish/conf.d/$n-prompt.fish")"; do
        MIG_NO_BACKUP=1 mig_rewrite "$f" "Zaktualizowano wygenerowany plik" -e "s#$o#$n#g"
    done
    p="$(mig_path "$XDG_CONFIG_HOME/$o" "$XDG_CONFIG_HOME/$n")/prompt"
    for f in "$p"/prompt.bash "$p"/prompt.zsh "$p"/prompt.fish "$p"/starship.toml; do
        MIG_NO_BACKUP=1 mig_rewrite "$f" "Zaktualizowano wygenerowany plik" -e "s#$o#$n#g"
    done
    for f in "$XDG_CONFIG_HOME/kitty/kitty.conf" "$XDG_CONFIG_HOME/foot/foot.ini" \
             "$HOME/.bashrc" "${ZDOTDIR:-$HOME}/.zshrc"; do
        mig_rewrite "$f" "Blok $o → $n" -e "/^# >>> $o >>>/,/^# <<< $o <<<\$/ s#$o#$n#g"
    done

    # Last: the old Quickshell config (install_config installs the new one).
    if [[ -e "$XDG_CONFIG_HOME/quickshell/$o" ]]; then
        if [[ $DRY_RUN == 1 ]]; then
            mig_note "Stara konfiguracja $XDG_CONFIG_HOME/quickshell/$o → kopia zapasowa"
        else
            mig_note "Stara konfiguracja $XDG_CONFIG_HOME/quickshell/$o → kopia zapasowa $(backup_path "$XDG_CONFIG_HOME/quickshell/$o")"
        fi
    fi
    summary "Migracja $o → $n – zmiany: ${#MIG_LOG[@]} (szczegóły wyżej, kopie zapasowe *.bak-*)"
}

# --no-config keeps the old Quickshell config (and with it the old name) in place: then
# nothing is migrated and the starting preferences go to the old settings/state folders.
PREFS_CONFIG_DIR="$XDG_CONFIG_HOME/$HS_NAME"
PREFS_STATE_DIR="$HS_STATE_DIR"
migrate_or_warn() {
    if [[ $DO_CONFIG == 1 ]]; then migrate_old_install; return; fi
    old_install_present || return 0
    if [[ -d "$XDG_CONFIG_HOME/quickshell/$HS_OLD_NAME" && ! -d "$HS_CONFIG_DST" ]]; then
        PREFS_CONFIG_DIR="$XDG_CONFIG_HOME/$HS_OLD_NAME"
        PREFS_STATE_DIR="$XDG_STATE_HOME/$HS_OLD_NAME"
    fi
    warn "Znaleziono instalację pod starą nazwą ($HS_OLD_NAME). --no-config: pomijam migrację –"
    warn "uruchom ./install.sh --no-deps, żeby przenieść ją na $HS_NAME."
}

# ------------------------------------------------------------ preferences --
# Merge "key": value pairs into a JSON object file without clobbering other keys.
# Usage: json_merge <file> <python-literal-free JSON object text>
json_merge() {
    local file="$1" patch="$2" tmp
    mkdir -p "$(dirname -- "$file")"
    tmp="$(mktemp "${file}.XXXXXX")"
    if command -v python3 >/dev/null; then
        python3 - "$file" "$patch" >"$tmp" <<'PY' || { rm -f -- "$tmp"; return 1; }
import json, sys
path, patch = sys.argv[1], json.loads(sys.argv[2])
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict):
        raise ValueError("not an object")
except FileNotFoundError:
    data = {}
data.update(patch)
json.dump(data, sys.stdout, indent=4, ensure_ascii=False)
sys.stdout.write("\n")
PY
    elif command -v jq >/dev/null; then
        if [[ -s "$file" ]]; then
            jq --argjson p "$patch" '. + $p' "$file" >"$tmp" || { rm -f -- "$tmp"; return 1; }
        else
            jq -n --argjson p "$patch" '$p' >"$tmp"
        fi
    elif [[ ! -s "$file" ]]; then
        printf '%s\n' "$patch" >"$tmp"
    else
        rm -f -- "$tmp"
        warn "Brak python3 i jq – nie mogę bezpiecznie scalić $file."
        return 1
    fi
    mv -f -- "$tmp" "$file"
}

# Theme colours as a JSON object (+ "dark"), read from the theme file.
theme_colors_json() {
    local f="$SCRIPT_DIR/config/themes/$1.json"
    if command -v python3 >/dev/null; then
        python3 -c 'import json,sys; t=json.load(open(sys.argv[1])); c=dict(t["colors"]); c["dark"]=bool(t.get("dark", True)); print(json.dumps(c))' "$f"
    elif command -v jq >/dev/null; then
        jq -c '.colors + {dark: (.dark // true)}' "$f"
    else
        printf '{}'
    fi
}

# Starting bar style / theme chosen with --bar-style / --theme (or in the TUI).
apply_prefs() {
    [[ -n "$BAR_STYLE" || -n "$THEME_ID" ]] || return 0
    step "Ustawienia startowe"
    local settings="$PREFS_CONFIG_DIR/settings.json"
    local theme_state="$PREFS_STATE_DIR/theme.json" wp_state="$PREFS_STATE_DIR/wallpaper.json"
    if [[ -n "$BAR_STYLE" ]]; then
        if [[ $DRY_RUN == 1 ]]; then
            sim; ok "[symulacja] $settings ← \"barStyle\": \"$BAR_STYLE\""
        elif json_merge "$settings" "{\"barStyle\": \"$BAR_STYLE\"}"; then
            ok "Styl paska: $BAR_STYLE ($settings)"
            summary "Styl paska: $BAR_STYLE"
        fi
    fi
    if [[ -n "$THEME_ID" ]]; then
        local name wp="" wpname
        name="$(sed -n 's/^[[:space:]]*"name":[[:space:]]*"\(.*\)",*[[:space:]]*$/\1/p' "$SCRIPT_DIR/config/themes/$THEME_ID.json" | head -n1)"
        wpname="$(sed -n 's/^[[:space:]]*"wallpaper":[[:space:]]*"\(.*\)",*[[:space:]]*$/\1/p' "$SCRIPT_DIR/config/themes/$THEME_ID.json" | head -n1)"
        wpname="${wpname##*/}"
        if [[ -n "$wpname" ]]; then
            if [[ -f "$WALLPAPER_DIR/$wpname" ]]; then wp="$WALLPAPER_DIR/$wpname"
            elif [[ -f "$HS_CONFIG_DST/assets/wallpapers/$wpname" ]]; then wp="$HS_CONFIG_DST/assets/wallpapers/$wpname"
            fi
        fi
        if [[ $DRY_RUN == 1 ]]; then
            sim; ok "[symulacja] $theme_state ← motyw \"$THEME_ID\" (${name:-$THEME_ID})"
            [[ -z "$wpname" ]] || ok "[symulacja] $wp_state ← tapeta ${wp:-$WALLPAPER_DIR/$wpname}"
            return 0
        fi
        if json_merge "$theme_state" "{\"theme\": \"$THEME_ID\", \"mode\": \"preset\", \"colors\": $(theme_colors_json "$THEME_ID")}"; then
            ok "Motyw startowy: ${name:-$THEME_ID}"
            summary "Motyw startowy: ${name:-$THEME_ID}"
        fi
        if [[ -n "$wp" ]] && json_merge "$wp_state" "{\"path\": \"$wp\"}"; then
            ok "Tapeta motywu: $wp"
        fi
    fi
}

# ----------------------------------------------------------------- dry run --
sim() { sleep "${LUASHELL_DRY_DELAY:-0.25}"; }

# May the dry run ask the real package manager? Not when simulating another distribution.
dry_can_query() { [[ -z "${LUASHELL_OS_RELEASE:-}" ]] && pm_present; }

# Walks through the same steps as main() without changing anything; prints the exact
# package manager commands for the detected (or simulated) distribution.
dry_run_main() {
    printf '%s%s %s – instalator %s%s(symulacja – nic nie zostanie zmienione)%s\n' \
        "$C_BOLD" "$C_MAGENTA" "$HS_NAME" "$C_RESET" "$C_DIM" "$C_RESET"
    local method=none n cmdline
    local -a pkgs=() target=()
    if [[ $DO_DEPS == 1 ]]; then
        step "Sprawdzanie systemu"
        sim
        distro_line
        case "$DISTRO_SUPPORT:$DISTRO_FAMILY" in
            full:*) ok "Obsługiwana wersja Ubuntu ($OS_VERSION)." ;;
            *:nixos|*:gentoo)
                warn "[symulacja] $OS_NAME: pakiety instalujesz ręcznie – instalator wypisze instrukcję i zakończy:"
                distro_manual_instructions
                print_summary
                return 0 ;;
            experimental:*) warn "[symulacja] Wsparcie eksperymentalne (nietestowane): $DISTRO_NOTE" ;;
            none:unknown)
                if [[ $FORCE == 1 ]]; then
                    warn "[symulacja] --force: nieznana dystrybucja – bez instalacji pakietów, build Quickshell ze źródeł. Potrzebne:"
                    distro_generic_needs
                else
                    err "[symulacja] Nieznana dystrybucja ($OS_NAME) – instalator odmówi bez --force"
                    err "(albo zainstaluj Quickshell sam i użyj --no-deps)."
                    return 1
                fi ;;
            none:*)
                if [[ $FORCE == 1 ]]; then
                    warn "[symulacja] --force: nieobsługiwane ($DISTRO_NOTE) – próbuję mimo to."
                else
                    err "[symulacja] Nieobsługiwane: $DISTRO_NOTE – instalator odmówi bez --force."
                    return 1
                fi ;;
        esac

        step "Zależności systemowe ($PM_LABEL)"
        distro_pm_cmd update
        if [[ ${#PM_CMD[@]} -gt 0 ]]; then info "sudo ${PM_CMD[*]}"; sim; fi
        sim
        if [[ $DO_BUILD == 1 ]]; then
            local expect="$DISTRO_QS_EXPECT" cand=""
            if qs_installed_ok && [[ $DO_REBUILD == 0 ]]; then
                ok "Quickshell już zainstalowany: $(luashell_qs_bin)"; expect=none
            elif [[ $FROM_SOURCE == 1 || -z "$DISTRO_PM" ]]; then
                expect=source
            elif dry_can_query; then
                cand="$(pkg_candidate quickshell)"
                if [[ -n "$cand" ]] && ver_ge "$(upstream_ver "$cand")" "$QS_PKG_MIN"; then expect=pkg
                elif [[ $expect != copr ]]; then expect=source
                fi
            fi
            case "$expect" in
                pkg)
                    method=pkg
                    if [[ -n "$DISTRO_APT_TARGET" ]]; then
                        target+=(quickshell); info "Quickshell: pakiet quickshell z $DISTRO_APT_TARGET."
                    else
                        pkgs+=(quickshell); info "Quickshell: pakiet quickshell z repozytorium ($PM_LABEL)${cand:+, wersja $cand}."
                    fi
                    if [[ $DISTRO_FAMILY == arch && -n "$AUR_HELPER" ]]; then
                        info "Gdyby repozytorium nie miało quickshell: $AUR_HELPER -S --needed --noconfirm quickshell (AUR)"
                    fi ;;
                copr)
                    if [[ $USE_COPR == 1 ]]; then
                        method=copr; pkgs+=(quickshell)
                        info "Quickshell z COPR (pakiet w Fedorze to 0.2.1 – za stary):"
                        ok "[symulacja] sudo dnf copr enable -y $QS_COPR"; sim
                    else
                        method=source; info "--no-copr: Quickshell zostanie zbudowany ze źródeł."
                    fi ;;
                auto)
                    method=source
                    info "Quickshell: jeśli repozytorium ma pakiet quickshell (>= $QS_PKG_MIN) – z $PM_LABEL, inaczej build ze źródeł (zakładam build)." ;;
                source) method=source ;;
            esac
        fi
        # Hyprland
        if ! command -v Hyprland >/dev/null && ! command -v hyprland >/dev/null && [[ $HYPR_MODE != no ]]; then
            case "$DISTRO_HYPR_SRC" in
                official) pkgs+=(hyprland); info "Hyprland nie jest zainstalowany – dodaję pakiet hyprland." ;;
                backports) target+=(hyprland); info "Hyprland nie jest zainstalowany – dodaję pakiet hyprland z $DISTRO_APT_TARGET." ;;
                copr)
                    if [[ $HYPR_MODE == yes && $USE_COPR == 1 ]]; then
                        ok "[symulacja] sudo dnf copr enable -y $HYPR_COPR"; pkgs+=(hyprland)
                        info "Hyprland z COPR $HYPR_COPR."
                    else
                        warn "Hyprland nie jest zainstalowany, a Fedora nie ma go w oficjalnych repo – użyj --with-hyprland (COPR $HYPR_COPR)."
                    fi ;;
                thirdparty) warn "Hyprland nie jest zainstalowany i nie ma go w repozytoriach Void – instrukcja: README (blackhole-vl)." ;;
                *) warn "Hyprland nie jest zainstalowany – zainstaluj go samodzielnie." ;;
            esac
        elif [[ $HYPR_MODE == no ]]; then
            info "--without-hyprland: nie instaluję Hyprlanda."
        fi
        if [[ -n "$DISTRO_PM" ]]; then
            pkgs=("${RUNTIME_PKGS[@]}" "${RUNTIME_OPT_PKGS[@]}" "${pkgs[@]}")
            [[ $method == source ]] && pkgs+=("${BUILD_PKGS[@]}" "${BUILD_OPT_PKGS[@]}")
            n=${#pkgs[@]}
            distro_install_cmdline; cmdline="$REPLY"
            info "Do zainstalowania ($n): ${pkgs[*]:0:6} …"; sim
            info "Polecenie: $cmdline ${pkgs[*]}"
            info "(pakiety opcjonalne, których nie ma w repozytorium, zostaną pominięte)"
            ok "[symulacja] $cmdline … ($n pakietów)"
            if [[ ${#target[@]} -gt 0 ]]; then
                distro_pm_cmd install-target
                ok "[symulacja] sudo ${PM_CMD[*]} ${target[*]}"
                n=$((n + ${#target[@]}))
            fi
            summary "$PM_LABEL: zainstalowano $n pakietów (symulacja)"
        else
            info "Pomijam instalację pakietów (nieznany menedżer pakietów)."
        fi
        [[ $method == copr ]] && summary "Quickshell z COPR $QS_COPR (symulacja)"
        [[ $method == pkg ]] && summary "Quickshell z $PM_LABEL (symulacja)"
        if [[ $method == source ]]; then
            step "Budowanie Quickshell ($QS_REF) ze źródeł"
            info "git clone $QS_REPO"; sim
            info "cmake -GNinja -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_INSTALL_PREFIX=$QS_PREFIX"; sim
            info "Kompilacja ($(nproc 2>/dev/null || echo 4) wątków, może potrwać kilka–kilkanaście minut)…"
            local i files=(core/qmlglobal core/generation core/popupanchor wayland/wlr_layershell
                wayland/hyprland/ipc services/pipewire/qml services/notifications/server
                services/upower/device services/mpris/player window/proxywindow launch/launch)
            for i in "${!files[@]}"; do
                printf '[%3d/%d] Building CXX object src/%s.cpp.o\n' $(( (i + 1) * 37 )) 412 "${files[$i]}"
                sim
            done
            printf '[412/412] Linking CXX executable src/quickshell\n'; sim
            info "sudo cmake --install"; sim
            ok "Quickshell zainstalowany: $QS_REF (symulacja)"
            summary "Quickshell $QS_REF zbudowany i zainstalowany w $QS_PREFIX (symulacja)"
        fi
    else
        info "Pomijam menedżer pakietów i instalację Quickshell."
    fi
    if [[ $DO_FONTS == 1 ]]; then
        step "Czcionki"
        info "Pobieranie JetBrainsMono Nerd Font (github.com/ryanoasis/nerd-fonts)…"; sim; sim
        ok "[symulacja] Zainstalowano do $NERD_FONT_DIR"
    fi
    migrate_or_warn
    if [[ $DO_CONFIG == 1 ]]; then
        step "Konfiguracja $HS_NAME"; sim
        ok "[symulacja] Konfiguracja Quickshell → $HS_CONFIG_DST"; sim
        ok "[symulacja] VERSION ($(head -n1 "$SCRIPT_DIR/VERSION" 2>/dev/null || echo '?')) → $HS_CONFIG_DST/VERSION"
        ok "[symulacja] luashell.conf → $HS_HYPR_DIR/luashell.conf"
        ok "[symulacja] luashell.lua → $HS_HYPR_DIR/luashell.lua"
        if [[ -e "$HS_HYPR_SETTINGS_CONF" ]]; then
            ok "[symulacja] $(basename -- "$HS_HYPR_SETTINGS_CONF") już istnieje – bez zmian"
        else
            ok "[symulacja] pusty $HS_HYPR_SETTINGS_CONF (tylko gdy go nie ma)"
        fi
    fi
    if [[ $DO_WALLPAPERS == 1 ]]; then
        step "Tapety"; sim
        ok "[symulacja] Domyślne tapety → $WALLPAPER_DIR (tylko gdy katalog jest pusty)"
    fi
    apply_prefs
    if [[ $DO_HYPR_CONFIG == 1 ]]; then
        step "Integracja z konfiguracją Hyprlanda"; sim
        if [[ -f "$HS_HYPR_DIR/hyprland.lua" ]]; then
            ok "[symulacja] Dopisano do $HS_HYPR_DIR/hyprland.lua: require(\"luashell\")"
        else
            ok "[symulacja] Dopisano do $HS_HYPR_DIR/hyprland.conf: source = $HS_HYPR_DIR/luashell.conf"
        fi
    fi
    print_summary
}

# ----------------------------------------------------------------- summary --
print_summary() {
    step "Gotowe!"
    local s
    for s in "${SUMMARY[@]}"; do ok "$s"; done
    printf '\n%sNastępne kroki:%s\n' "$C_BOLD" "$C_RESET"
    if [[ $DO_HYPR_CONFIG == 0 ]]; then
        printf '  1. Dołącz skróty i autostart do konfiguracji Hyprlanda:\n'
        printf '       hyprland.conf:  %ssource = %s/luashell.conf%s\n' "$C_CYAN" "$HS_HYPR_DIR" "$C_RESET"
        printf '       hyprland.lua:   %srequire("luashell")%s\n' "$C_CYAN" "$C_RESET"
        printf '     (albo uruchom: ./install.sh --no-deps --hypr-config)\n'
    else
        printf '  1. Konfiguracja Hyprlanda zaktualizowana.\n'
    fi
    printf '  2. Zaloguj się do sesji Hyprland (albo w działającej sesji: %sqs -c luashell -n -d%s).\n' "$C_CYAN" "$C_RESET"
    printf '  3. SUPER+D – launcher, SUPER+Escape – menu zasilania, SUPER+T – motywy, SUPER+W – tapety,\n'
    printf '     SUPER+/ (lub SUPER+F1) – ściąga ze wszystkimi skrótami.\n'
    printf '  4. Własne motywy (JSON): %s~/.config/luashell/themes/%s, czcionki: %s/common/Theme.qml\n' "$C_CYAN" "$C_RESET" "$HS_CONFIG_DST"
    printf '\n  Logi: %sqs log -c luashell%s    Odinstalowanie: %s./uninstall.sh%s\n' \
        "$C_CYAN" "$C_RESET" "$C_CYAN" "$C_RESET"
}

# -------------------------------------------------------------------- main --
main() {
    detect_os
    if [[ $DRY_RUN == 1 ]]; then dry_run_main; return $?; fi
    printf '%s%s %s – instalator %s\n' "$C_BOLD" "$C_MAGENTA" "$HS_NAME" "$C_RESET"
    if [[ $DO_DEPS == 1 ]]; then
        check_os
        command -v sudo >/dev/null || [[ "$SUDO" != sudo ]] || die "Brak sudo."
        install_deps
        case "$QS_METHOD" in
            source) build_quickshell ;;
            aur) install_quickshell_aur ;;
            pkg|copr) summary "Quickshell z $PM_LABEL$( [[ $QS_METHOD == copr ]] && echo " (COPR $QS_COPR)"): $(pkg_candidate quickshell)" ;;
        esac
    else
        info "Pomijam menedżer pakietów i instalację Quickshell."
    fi
    if [[ $DO_FONTS == 1 ]]; then install_fonts; fi
    migrate_or_warn
    if [[ $DO_CONFIG == 1 ]]; then install_config; fi
    if [[ $DO_WALLPAPERS == 1 ]]; then install_wallpapers; fi
    apply_prefs
    if [[ $DO_HYPR_CONFIG == 1 ]]; then setup_hypr_config; fi
    check_wallpaper_autostart
    check_conflicts
    command -v qs >/dev/null || warn "Nie znaleziono 'qs' w PATH – $HS_NAME nie wystartuje bez Quickshell."
    if command -v qs >/dev/null && ! qs_installed_ok && [[ $DRY_RUN != 1 ]]; then
        warn "Quickshell w PATH ($(command -v qs), wersja $(installed_qs_ver || true)) jest za stary – $HS_NAME wymaga >= $QS_PKG_MIN i nie wystartuje."
        warn "Zbuduj nowy: ./install.sh --yes --rebuild (Quickshell $QS_REF_DEFAULT w $QS_PREFIX; starego nie trzeba usuwać)."
    fi
    print_summary
}

main "$@"
