# shellcheck shell=bash
# Shared helpers for install.sh / uninstall.sh. Source this file, do not run it.

# Project name used in new user-facing strings (kept in one place for a future rename).
HS_NAME="${HS_NAME:-luashell}"

# Deprecated HYPRSHELL_* variables (the project name before 0.5.0) still work: each one is
# copied to its LUASHELL_* name unless that is set already.
for _hs_v in $(compgen -v HYPRSHELL_); do
    _hs_n="LUASHELL_${_hs_v#HYPRSHELL_}"
    [[ -n "${!_hs_n+x}" ]] || export "$_hs_n=${!_hs_v}"
done
unset _hs_v _hs_n

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
    C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'; C_MAGENTA=$'\033[35m'; C_CYAN=$'\033[36m'
else
    C_RESET=''; C_BOLD=''; C_DIM=''; C_RED=''; C_GREEN=''; C_YELLOW=''
    C_BLUE=''; C_MAGENTA=''; C_CYAN=''
fi
export C_RESET C_BOLD C_DIM C_RED C_GREEN C_YELLOW C_BLUE C_MAGENTA C_CYAN

step()  { printf '\n%s==>%s %s%s%s\n' "$C_MAGENTA$C_BOLD" "$C_RESET" "$C_BOLD" "$*" "$C_RESET"; }
info()  { printf '%s  ->%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()    { printf '%s  ✓%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '%s  !%s %s\n' "$C_YELLOW$C_BOLD" "$C_RESET" "$*" >&2; }
err()   { printf '%s  ✗ %s%s\n' "$C_RED$C_BOLD" "$*" "$C_RESET" >&2; }
die()   { err "$*"; exit 1; }

# ASSUME_YES must be set by the caller (0/1).
confirm() {
    local prompt="$1" default="${2:-y}" reply hint
    if [[ "${ASSUME_YES:-0}" == 1 ]]; then return 0; fi
    if [[ ! -t 0 ]]; then
        # Non-interactive without --yes: take the default.
        [[ "$default" == y ]]; return
    fi
    if [[ "$default" == y ]]; then hint='[T/n]'; else hint='[t/N]'; fi
    read -r -p "$(printf '%s  ?%s %s %s ' "$C_CYAN$C_BOLD" "$C_RESET" "$prompt" "$hint")" reply || reply=''
    reply="${reply:-$default}"
    [[ "$reply" =~ ^[YyTt] ]]
}

timestamp() { date +%Y%m%d-%H%M%S; }

# Move a file/dir out of the way with a timestamped suffix. Prints the new path.
backup_path() {
    local path="$1" bak
    bak="${path}.bak-$(timestamp)"
    mv -- "$path" "$bak"
    printf '%s' "$bak"
}

# Marker used for lines appended to the user's Hyprland config.
LUASHELL_MARKER='# luashell (added by luashell install.sh)'
export LUASHELL_MARKER
# The project name before 0.5.0: install.sh migrates such installs, uninstall.sh removes both.
HS_OLD_NAME="hyprshell"
HS_OLD_MARKER="# $HS_OLD_NAME (added by $HS_OLD_NAME install.sh)"
export HS_OLD_NAME HS_OLD_MARKER

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"

HS_CONFIG_DST="$XDG_CONFIG_HOME/quickshell/luashell"
HS_HYPR_DIR="$XDG_CONFIG_HOME/hypr"
HS_STATE_DIR="$XDG_STATE_HOME/luashell"
HS_CACHE_DIR="$XDG_CACHE_HOME/luashell"
HS_MANIFEST="$HS_STATE_DIR/quickshell-install_manifest.txt"
# Hyprland settings written by the settings panel; luashell.conf sources it.
HS_HYPR_SETTINGS_CONF="$HS_HYPR_DIR/luashell-settings.conf"
export HS_CONFIG_DST HS_HYPR_DIR HS_STATE_DIR HS_CACHE_DIR HS_MANIFEST HS_HYPR_SETTINGS_CONF
