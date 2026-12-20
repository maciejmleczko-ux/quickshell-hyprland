#!/usr/bin/env bash
# hyprshell – instalacja jednym poleceniem:
#
#   bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh)
#
# Klonuje (albo aktualizuje) repozytorium do ~/.local/share/hyprshell/src i uruchamia
# interaktywny instalator (TUI). Opcje po "--" trafiają prosto do install.sh, bez TUI:
#
#   bash <(curl -fsSL …/bootstrap.sh) -- --yes --hypr-config
#
# Zmienne środowiskowe:
#   HYPRSHELL_REF    gałąź lub tag do pobrania (domyślnie: main)
#   HYPRSHELL_DIR    katalog na źródła (domyślnie: ${XDG_DATA_HOME:-~/.local/share}/hyprshell/src)
#   HYPRSHELL_REPO   adres repozytorium git
#
# Działa też jako `curl … | bash` – wtedy klawisze są czytane z /dev/tty.
# Skrypt nie wykonuje niczego poza kodem z tego repozytorium (install.sh / scripts/tui.sh).
set -euo pipefail

# Everything lives in functions and runs from the last line, so a truncated download
# (curl | bash) can never execute half a script.

hs_main() {
    local repo="${HYPRSHELL_REPO:-https://github.com/maciejmleczko-ux/quickshell-hyprland.git}"
    local ref="${HYPRSHELL_REF:-main}"
    local dest="${HYPRSHELL_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/hyprshell/src}"
    local bold="" dim="" red="" green="" blue="" reset=""
    if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
        bold=$'\e[1m' dim=$'\e[2m' red=$'\e[31m' green=$'\e[32m' blue=$'\e[34m' reset=$'\e[0m'
    fi
    say()  { printf '%s::%s %s\n' "$blue$bold" "$reset" "$*"; }
    fail() { printf '%s✗ %s%s\n' "$red$bold" "$*" "$reset" >&2; exit 1; }

    # Keys for prompts (and the TUI) come from the terminal, also under `curl | bash`.
    local tty_in=""
    if [[ -t 0 ]]; then tty_in=/dev/stdin
    elif { : </dev/tty; } 2>/dev/null; then tty_in=/dev/tty
    fi

    # Arguments: everything after an optional leading "--" goes to install.sh.
    [[ "${1:-}" == "--" ]] && shift

    [[ $EUID -ne 0 ]] || fail "Nie uruchamiaj jako root – instalator sam poprosi o sudo."

    printf '%shyprshell%s %s– instalacja z %s (%s)%s\n' "$bold" "$reset" "$dim" "${repo%.git}" "$ref" "$reset"

    if ! command -v git >/dev/null 2>&1; then
        command -v apt-get >/dev/null 2>&1 || fail "Brak git. Zainstaluj go i uruchom polecenie ponownie."
        say "Do pobrania repozytorium potrzebny jest git."
        local reply="t"
        if [[ -n "$tty_in" ]]; then
            read -r -p "   Zainstalować go teraz (sudo apt install git)? [T/n] " reply <"$tty_in" || reply=""
        fi
        [[ "${reply:-t}" =~ ^[TtYy] ]] || fail "Przerwano – bez git nie da się pobrać hyprshell."
        if [[ -n "$tty_in" ]]; then
            # shellcheck disable=SC2024  # the redirect is only stdin for the sudo password prompt
            sudo apt-get install -y git <"$tty_in" || fail "Nie udało się zainstalować git."
        else
            sudo -n apt-get install -y git || fail "Nie udało się zainstalować git (brak terminala na hasło sudo)."
        fi
    fi

    if [[ -d "$dest/.git" ]]; then
        say "Aktualizuję $dest"
        git -C "$dest" remote set-url origin "$repo"
        if [[ -n "$(git -C "$dest" status --porcelain 2>/dev/null)" ]]; then
            say "Lokalne zmiany w $dest – odkładam je (git stash)."
            git -C "$dest" stash push --include-untracked -m "hyprshell bootstrap $(date +%F-%T)" >/dev/null
        fi
        git -C "$dest" fetch --depth 1 origin "$ref" || fail "git fetch nie powiódł się (sieć? gałąź '$ref'?)."
        if [[ "$ref" =~ ^v[0-9] ]]; then   # a tag: detached HEAD
            git -C "$dest" -c advice.detachedHead=false checkout --force --detach FETCH_HEAD
        else
            git -C "$dest" checkout --force -B "$ref" FETCH_HEAD >/dev/null 2>&1
        fi
    elif [[ -e "$dest" && -n "$(ls -A "$dest" 2>/dev/null)" ]]; then
        fail "$dest istnieje i nie jest repozytorium git – usuń go albo ustaw HYPRSHELL_DIR."
    else
        say "Pobieram hyprshell do $dest"
        mkdir -p "$(dirname -- "$dest")"
        git clone --depth 1 --branch "$ref" "$repo" "$dest" || fail "git clone nie powiódł się (sieć? gałąź '$ref'?)."
    fi
    printf '%s✓%s %s\n' "$green" "$reset" "$(git -C "$dest" log -1 --format='%h %s (%cr)')"

    [[ -f "$dest/install.sh" ]] || fail "W $dest brakuje install.sh."

    if [[ $# -gt 0 ]]; then
        # Non-interactive: straight to install.sh with the given options.
        if [[ -n "$tty_in" && "$tty_in" != /dev/stdin ]]; then
            exec bash "$dest/install.sh" "$@" <"$tty_in"
        fi
        exec bash "$dest/install.sh" "$@"
    fi
    if [[ -t 1 && -n "$tty_in" ]]; then
        if [[ "$tty_in" != /dev/stdin ]]; then exec bash "$dest/scripts/tui.sh" <"$tty_in"; fi
        exec bash "$dest/scripts/tui.sh"
    fi
    say "Brak interaktywnego terminala – uruchom instalator z opcjami, np.:"
    printf '   %s/install.sh --yes --hypr-config\n' "$dest"
    exit 1
}

hs_main "$@"
