#!/usr/bin/env bash
# hyprshell – deinstalator
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/common.sh
source "$SCRIPT_DIR/scripts/common.sh"

ASSUME_YES=0
PURGE_QS=0
KEEP_HYPR=0

usage() {
    cat <<EOF
${C_BOLD}hyprshell – deinstalator${C_RESET}

Użycie: ./uninstall.sh [opcje]

  --help                 pokaż tę pomoc
  --purge-quickshell     usuń też Quickshell zbudowany przez install.sh
                         (pliki z manifestu instalacji CMake) lub pakiet apt 'quickshell'
  --keep-hypr            nie ruszaj ~/.config/hypr (hyprshell.conf/.lua i dołączeń)
  --yes, -y              nie pytaj o potwierdzenie
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help) usage; exit 0 ;;
        --purge-quickshell) PURGE_QS=1 ;;
        --keep-hypr) KEEP_HYPR=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        *) usage >&2; die "Nieznana opcja: $1" ;;
    esac
    shift
done
export ASSUME_YES

[[ $EUID -ne 0 ]] || die "Nie uruchamiaj jako root."

stop_shell() {
    if command -v qs >/dev/null && qs list -c hyprshell >/dev/null 2>&1; then
        info "Zatrzymuję działającą instancję hyprshell"
        qs kill -c hyprshell >/dev/null 2>&1 || true
    fi
}

remove_config() {
    step "Konfiguracja Quickshell"
    if [[ -e "$HS_CONFIG_DST" || -L "$HS_CONFIG_DST" ]]; then
        if confirm "Usunąć $HS_CONFIG_DST (wraz z Twoimi zmianami w Theme.qml)?" n; then
            stop_shell
            rm -rf -- "$HS_CONFIG_DST"
            ok "Usunięto $HS_CONFIG_DST"
        else
            info "Pozostawiono $HS_CONFIG_DST"
        fi
    else
        ok "Brak $HS_CONFIG_DST – nic do zrobienia."
    fi
    local old=()
    shopt -s nullglob
    old=("$HS_CONFIG_DST".bak-*)
    shopt -u nullglob
    if [[ ${#old[@]} -gt 0 ]]; then
        info "Kopie zapasowe (nie usuwam): ${old[*]}"
    fi
}

# Remove the marker line and the include line that follows it.
strip_include() {
    local file="$1" pattern="$2" bak tmp
    [[ -f "$file" ]] || return 0
    if ! grep -qE -- "$pattern" "$file" && ! grep -qF -- "$HYPRSHELL_MARKER" "$file"; then
        ok "$(basename -- "$file"): brak dołączenia hyprshell."
        return 0
    fi
    bak="${file}.bak-$(timestamp)"
    cp -a -- "$file" "$bak"
    tmp="$(mktemp)"
    # Drop our marker + include line, then trailing blank lines left behind.
    grep -vF -- "$HYPRSHELL_MARKER" "$file" | grep -vE -- "$pattern" \
        | sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}' >"$tmp" || true
    cat -- "$tmp" >"$file"
    rm -f -- "$tmp"
    ok "Usunięto dołączenie hyprshell z $file (kopia: $bak)"
}

remove_hypr() {
    step "Konfiguracja Hyprlanda"
    strip_include "$HS_HYPR_DIR/hyprland.conf" '^[[:space:]]*source[[:space:]]*=.*hyprshell\.conf[[:space:]]*$'
    strip_include "$HS_HYPR_DIR/hyprland.lua" '^[[:space:]]*require[[:space:]]*\(?[[:space:]]*["'"'"']hyprshell["'"'"'][[:space:]]*\)?[[:space:]]*$'
    local f
    for f in "$HS_HYPR_DIR/hyprshell.conf" "$HS_HYPR_DIR/hyprshell.lua"; do
        if [[ -f "$f" ]]; then rm -f -- "$f"; ok "Usunięto $f"; fi
    done
}

purge_quickshell() {
    step "Quickshell"
    if [[ -f "$HS_MANIFEST" ]]; then
        info "Pliki z manifestu: $HS_MANIFEST"
        sed 's/^/     /' "$HS_MANIFEST"
        confirm "Usunąć powyższe pliki (sudo)?" n || { info "Pominięto."; return; }
        local f
        while IFS= read -r f; do
            [[ -n "$f" ]] || continue
            case "$f" in
                /*) ;;
                *) warn "Pomijam ścieżkę względną: $f"; continue ;;
            esac
            if [[ -e "$f" || -L "$f" ]]; then sudo rm -f -- "$f"; fi
        done <"$HS_MANIFEST"
        rm -f -- "$HS_MANIFEST" "$HS_STATE_DIR/quickshell-ref"
        ok "Usunięto Quickshell zbudowany ze źródeł."
        if [[ -d "$HS_CACHE_DIR/quickshell-src" ]] && confirm "Usunąć też źródła $HS_CACHE_DIR/quickshell-src?" y; then
            # build/install_manifest.txt is root-owned (written by sudo cmake --install).
            sudo rm -rf -- "$HS_CACHE_DIR/quickshell-src"
            ok "Usunięto źródła."
        fi
    elif dpkg-query -W -f='${Status}' quickshell 2>/dev/null | grep -q 'install ok installed'; then
        if confirm "Odinstalować pakiet apt 'quickshell'?" n; then
            sudo apt-get remove -y quickshell
        fi
    else
        warn "Nie znaleziono manifestu instalacji ani pakietu quickshell – nic do usunięcia."
        command -v qs >/dev/null && warn "'qs' nadal jest w $(command -v qs) (zainstalowany inną metodą)."
    fi
    rmdir -- "$HS_STATE_DIR" 2>/dev/null || true
}

main() {
    printf '%s%s hyprshell – deinstalator %s\n' "$C_BOLD" "$C_MAGENTA" "$C_RESET"
    remove_config
    if [[ $KEEP_HYPR == 0 ]]; then remove_hypr; fi
    if [[ $PURGE_QS == 1 ]]; then purge_quickshell; fi
    step "Gotowe"
    info "Pakiety apt instalowane jako zależności (pipewire, upower, …) nie zostały usunięte."
    info "JetBrainsMono Nerd Font (jeśli pobrany): $XDG_DATA_HOME/fonts/JetBrainsMonoNerd"
    if [[ $KEEP_HYPR == 0 ]]; then info "Przeładuj Hyprlanda: hyprctl reload"; fi
}

main "$@"
