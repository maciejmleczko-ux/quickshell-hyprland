#!/usr/bin/env bash
# Tildes in the texts are shown to the user, not expanded; trap handlers are called indirectly.
# shellcheck disable=SC2088,SC2317
# luashell – interaktywny instalator (TUI).
# Czysty bash + sekwencje ANSI: bez gum/whiptail/dialog. Uruchamiany przez ./install.sh
# (bez opcji, w terminalu) oraz przez bootstrap.sh. Wszystko, co faktycznie instaluje,
# robi install.sh / uninstall.sh – TUI tylko zbiera wybory i pokazuje postęp.
#
#   LUASHELL_TUI_DEMO=1 / LUASHELL_DRY_RUN=1     symulacja (install.sh --dry-run)
#   NO_COLOR=1                                   bez kolorów
#   TERM=dumb albo brak terminala                zwykłe pytania zamiast TUI
#
# Nie używamy `set -e`: pętle TUI opierają się na `read -t`, które kończy się kodem != 0.
set -uo pipefail

TUI_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd -- "$TUI_DIR/.." && pwd)"
INSTALL_SH="$REPO_DIR/install.sh"
UNINSTALL_SH="$REPO_DIR/uninstall.sh"

# ${#s} i ${s:0:n} muszą liczyć znaki, a nie bajty (polskie litery, ramki).
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
    *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) ;;
    *) export LC_ALL=C.UTF-8 ;;
esac

# Deprecated HYPRSHELL_* variables (the project name before 0.5.0) still work: each one is
# copied to its LUASHELL_* name unless that is set already.
for _hs_v in $(compgen -v HYPRSHELL_); do
    _hs_n="LUASHELL_${_hs_v#HYPRSHELL_}"
    [[ -n "${!_hs_n+x}" ]] || export "$_hs_n=${!_hs_v}"
done
unset _hs_v _hs_n

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
LOG_FILE="$XDG_CACHE_HOME/luashell/install.log"
SETTINGS_FILE="$XDG_CONFIG_HOME/luashell/settings.json"
THEME_STATE="$XDG_STATE_HOME/luashell/theme.json"
OS_RELEASE="${LUASHELL_OS_RELEASE:-/etc/os-release}"

DEMO=0
[[ "${LUASHELL_TUI_DEMO:-0}" == 1 || "${LUASHELL_DRY_RUN:-0}" == 1 ]] && DEMO=1

# Distribution detection and package data (family, package manager, support level).
# shellcheck source=scripts/distros.sh
source "$TUI_DIR/distros.sh"
distro_detect "$OS_RELEASE"
distro_pm_label; PM="$REPLY"

# ═══════════════════════════════════════════════════════════════════ dane ══

COMP_LABEL=("Zależności ($PM)" "Quickshell" "Czcionki" "Konfiguracja powłoki" "Tapety" "Integracja z Hyprlandem")
COMP_DESC=(
    "pakiety Qt 6, PipeWire, UPower, czcionki"
    "silnik powłoki: pakiet lub build"
    "Inter + JetBrainsMono Nerd Font (ikony)"
    "~/.config/quickshell/luashell + skróty"
    "domyślne tapety → ~/Pictures/Wallpapers"
    "dopisz source do hyprland.conf / .lua"
)
COMP_ON=(1 1 1 1 1 1)
C_DEPS=0 C_QS=1 C_FONTS=2 C_CONFIG=3 C_WALLS=4 C_HYPR=5
C_HYPRPKG=-1        # "Hyprland" (the compositor package) – added by detect_system when missing
MANUAL=0            # 1 = no automatic packages on this distribution (NixOS, Gentoo, unknown, too old)

QS_SRC=0            # 0 = auto (pakiet, jeśli jest), 1 = zawsze ze źródeł
BAR=0 BAR0=0        # 0 = wyspa, 1 = płaski   (BAR0 = stan początkowy)
THEME=0 THEME0=0    # indeks w THEME_IDS

THEME_IDS=() THEME_NAMES=() THEME_SW=()

load_themes() {
    local f id name order line sw k v
    local -a rows=()
    for f in "$REPO_DIR"/config/themes/*.json; do
        [[ -f "$f" ]] || continue
        id="${f##*/}"; id="${id%.json}"
        name="$(json_str "$f" name)"
        order="$(sed -n 's/^[[:space:]]*"order":[[:space:]]*\([0-9]*\).*/\1/p' "$f" | head -n1)"
        sw=""
        for k in bg surface fg accent accentAlt good warn bad; do
            v="$(json_str "$f" "$k")"; sw+="${v#\#} "
        done
        rows+=("$(printf '%05d\t%s\t%s\t%s' "${order:-999}" "$id" "${name:-$id}" "$sw")")
    done
    while IFS=$'\t' read -r _ id name sw; do
        THEME_IDS+=("$id"); THEME_NAMES+=("$name"); THEME_SW+=("$sw")
    done < <(printf '%s\n' "${rows[@]}" | sort)
}

# First "key": "value" in a (pretty-printed) JSON file.
json_str() { sed -n "s/^[[:space:]]*\"$2\":[[:space:]]*\"\\([^\"]*\\)\".*/\\1/p" "$1" 2>/dev/null | head -n1; }

load_current_prefs() {
    local cur i
    # Not migrated yet (name before 0.5.0): read the old files.
    [[ -f "$SETTINGS_FILE" ]] || SETTINGS_FILE="$XDG_CONFIG_HOME/hyprshell/settings.json"
    [[ -f "$THEME_STATE" ]] || THEME_STATE="$XDG_STATE_HOME/hyprshell/theme.json"
    if [[ -f "$SETTINGS_FILE" ]] && [[ "$(json_str "$SETTINGS_FILE" barStyle)" == flat ]]; then BAR=1; fi
    cur="catppuccin-mocha"
    [[ -f "$THEME_STATE" ]] && cur="$(json_str "$THEME_STATE" theme)"
    for i in "${!THEME_IDS[@]}"; do [[ "${THEME_IDS[$i]}" == "${cur:-catppuccin-mocha}" ]] && THEME=$i; done
    BAR0=$BAR THEME0=$THEME
}

SYS_OS="" SYS_HYPR="" SYS_QS="" QS_APT=0 IS_GIT=0 INSTALLED=0
detect_system() {
    SYS_OS="$DISTRO_NAME"
    [[ -n "$SYS_OS" && "$SYS_OS" != unknown ]] || SYS_OS="$(uname -s)"
    if command -v Hyprland >/dev/null 2>&1; then
        SYS_HYPR="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1)"
    fi
    if [[ -z "$SYS_HYPR" ]] && command -v hyprctl >/dev/null 2>&1; then
        SYS_HYPR="$(hyprctl version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1)"
        [[ -n "$SYS_HYPR" ]] || SYS_HYPR="?"
    fi
    # A usable Quickshell: the one install.sh builds into /usr/local first, else the qs in PATH.
    # One older than QS_PKG_MIN (e.g. 0.2.x from Nix) doesn't count – it gets a new build beside it.
    local qb v
    for qb in "${LUASHELL_PREFIX:-/usr/local}/bin/qs" "$(command -v qs 2>/dev/null)"; do
        [[ -n "$qb" && -x "$qb" ]] || continue
        v="$("$qb" --version 2>&1 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1)"
        if [[ -n "$v" ]] && ver_ge "$v" "$QS_PKG_MIN"; then SYS_QS="$v"; break; fi
    done
    # QS_APT = Quickshell comes from a package (repo / COPR / backports) – not a source build.
    QS_APT=0
    if (( DEMO )) || [[ -n "${LUASHELL_OS_RELEASE:-}" ]] || ! pm_present; then
        [[ $DISTRO_QS_EXPECT == pkg || $DISTRO_QS_EXPECT == copr ]] && QS_APT=1
    else
        local cand
        cand="$(pm_candidate quickshell)"
        if [[ -n "$cand" ]] && ver_ge "$(upstream_ver "$cand")" "$QS_PKG_MIN"; then QS_APT=1
        elif [[ $DISTRO_QS_EXPECT == copr ]]; then QS_APT=1
        fi
    fi
    case "$DISTRO_QS_EXPECT" in
        pkg) COMP_DESC[C_QS]="silnik powłoki: pakiet $PM" ;;
        copr) COMP_DESC[C_QS]="silnik powłoki: z COPR (Fedora)" ;;
        auto) COMP_DESC[C_QS]="silnik powłoki: pakiet z repo albo build" ;;
        *) COMP_DESC[C_QS]="silnik powłoki: build ze źródeł (~10–15 min)" ;;
    esac
    (( QS_APT )) && [[ $DISTRO_QS_EXPECT == auto ]] && COMP_DESC[C_QS]="silnik powłoki: pakiet $PM"
    # No automatic packages: NixOS, Gentoo, unknown or too old distributions.
    if [[ $DISTRO_SUPPORT == none ]]; then
        MANUAL=1; COMP_ON[C_DEPS]=0; COMP_ON[C_QS]=0
        COMP_DESC[C_DEPS]="ręcznie – zob. README (Obsługiwane dystrybucje)"
        COMP_DESC[C_QS]="ręcznie – zob. README"
    fi
    # The Hyprland compositor itself, when it is not installed yet.
    if [[ -z "$SYS_HYPR" && $C_HYPRPKG -lt 0 && $MANUAL == 0 ]]; then
        C_HYPRPKG=${#COMP_LABEL[@]}
        COMP_LABEL+=("Hyprland")
        case "$DISTRO_HYPR_SRC" in
            official) COMP_DESC+=("kompozytor – pakiet hyprland ($PM)"); COMP_ON+=(1) ;;
            backports) COMP_DESC+=("pakiet hyprland z $DISTRO_APT_TARGET"); COMP_ON+=(1) ;;
            copr) COMP_DESC+=("z COPR $HYPR_COPR (pytanie o zgodę)"); COMP_ON+=(0) ;;
            *) COMP_DESC+=("brak w repozytoriach – instrukcja w README"); COMP_ON+=(0) ;;
        esac
    fi
    git -C "$REPO_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1 && IS_GIT=1
    if [[ -d "$XDG_CONFIG_HOME/quickshell/luashell" ]]; then INSTALLED=1
    elif [[ -d "$XDG_CONFIG_HOME/quickshell/hyprshell" ]]; then INSTALLED=2   # name before 0.5.0
    fi
    return 0
}

# ═════════════════════════════════════════════════════════════════ kolory ══

declare -A HEX=(
    [text]=cdd6f4 [sub]=a6adc8 [dim]=7f849c [faint]=585b70 [line]=45475a
    [blue]=89b4fa [mauve]=cba6f7 [pink]=f5c2e7 [green]=a6e3a1 [yellow]=f9e2af
    [red]=f38ba8 [teal]=94e2d5 [base]=1e1e2e [sel]=313244
)
declare -A A16=(
    [text]=97 [sub]=37 [dim]=90 [faint]=90 [line]=90 [blue]=94 [mauve]=95 [pink]=95
    [green]=92 [yellow]=93 [red]=91 [teal]=96 [base]=30 [sel]=100
)
CMODE=24
declare -A FG=() BG=()
RST=$'\e[0m' BOLD=$'\e[1m'

init_colors() {
    local n
    if [[ -n "${NO_COLOR:-}" ]]; then CMODE=0
    elif [[ "${COLORTERM:-}" == *truecolor* || "${COLORTERM:-}" == *24bit* ]]; then CMODE=24
    else
        n="$(tput colors 2>/dev/null || echo 8)"
        if [[ "$n" -ge 256 ]]; then CMODE=256; else CMODE=16; fi
    fi
    local k
    for k in "${!HEX[@]}"; do
        if [[ $CMODE == 0 ]]; then FG[$k]=""; BG[$k]=""
        elif [[ $CMODE == 16 ]]; then FG[$k]=$'\e['"${A16[$k]}m"; BG[$k]=$'\e['"$(( ${A16[$k]} + 10 ))m"
        else hex_esc 38 "${HEX[$k]}"; FG[$k]=$REPLY; hex_esc 48 "${HEX[$k]}"; BG[$k]=$REPLY
        fi
    done
    if [[ $CMODE == 0 ]]; then
        FG[dim]=$'\e[2m'; FG[faint]=$'\e[2m'; FG[line]=$'\e[2m'; BG[sel]=$'\e[7m'; BG[blue]=$'\e[7m'
    fi
}

# hex_esc <38|48> <rrggbb>  -> REPLY (truecolor or 256)
hex_esc() { rgb_esc "$1" $((16#${2:0:2})) $((16#${2:2:2})) $((16#${2:4:2})); }
rgb_esc() {
    if [[ $CMODE == 24 ]]; then printf -v REPLY '\e[%d;2;%d;%d;%dm' "$1" "$2" "$3" "$4"
    elif [[ $CMODE == 256 ]]; then
        printf -v REPLY '\e[%d;5;%dm' "$1" $(( 16 + 36 * (($2 * 5 + 127) / 255) + 6 * (($3 * 5 + 127) / 255) + ($4 * 5 + 127) / 255 ))
    else REPLY=""
    fi
}

# Gradient #89b4fa → #cba6f7 → #f5c2e7; t in 0..1000 -> GR GG GB
grad() {
    local t=$1 a b u
    if (( t < 500 )); then a=89b4fa b=cba6f7 u=$(( t * 2 ))
    else a=cba6f7 b=f5c2e7 u=$(( (t - 500) * 2 ))
    fi
    GR=$(( 16#${a:0:2} + (16#${b:0:2} - 16#${a:0:2}) * u / 1000 ))
    GG=$(( 16#${a:2:2} + (16#${b:2:2} - 16#${a:2:2}) * u / 1000 ))
    GB=$(( 16#${a:4:2} + (16#${b:4:2} - 16#${a:4:2}) * u / 1000 ))
}

# ═══════════════════════════════════════════════════════════════════ logo ══
# The wordmark LUASHELL in solid block letters ("LUA" in the brand gradient, "SHELL" in the
# text colour – like the logo in assets/logo/) and, on terminals ≥ 100 columns, the mark to
# its left: a crescent moon (half-blocks, 14 × 10 "pixels") cradling the island pill.

LOGO_WORD=(
    "██      ██   ██ ▄█████▄ ▄██████ ██   ██ ███████ ██      ██     "
    "██      ██   ██ ██   ██ ██      ██   ██ ██      ██      ██     "
    "██      ██   ██ ███████ ▀█████▄ ███████ ██████  ██      ██     "
    "██      ██   ██ ██   ██      ██ ██   ██ ██      ██      ██     "
    "███████ ▀█████▀ ██   ██ ██████▀ ██   ██ ███████ ███████ ███████"
)
LOGO_LUA_W=24        # columns of "LUA" (gradient); the rest is "SHELL"
# Mark pixels: 10 rows (two per text row), # = moon.
LOGO_MARK_PX=(
    "...###......."
    ".####........"
    "####........."
    "###.........."
    "###.........."
    "####........."
    "#####.....##."
    ".##########.."
    "..########..."
    "....####....."
)
LOGO_MARK_W=14 LOGO_PILL_ROW=1 LOGO_PILL_COL=6     # the pill: text row 1, columns 6…13
LOGO_PILL="▐● ━━ •▌"
LOGO_H=${#LOGO_WORD[@]}
LOGO_WW=${#LOGO_WORD[0]}
LOGO_FW=$(( LOGO_MARK_W + 3 + LOGO_WW ))
LOGO=()              # plain lines (text mode): mark + word
LOGO_CACHE=()        # rendered lines: mark + word
LOGO_CACHE_W=()      # rendered lines: word only (narrow terminals)

# logo_fg <hex> <16-colour code> -> REPLY = foreground escape (any colour mode)
logo_fg() { if [[ $CMODE == 0 ]]; then REPLY=""; elif [[ $CMODE == 16 ]]; then REPLY=$'\e['"$2m"; else hex_esc 38 "$1"; fi; }

build_logo() {
    LOGO_CACHE=() LOGO_CACHE_W=() LOGO=()
    local r c ch line t esc last w=$LOGO_WW mark plain top bot pc
    for r in "${!LOGO_WORD[@]}"; do
        # ── word
        line="" last=""
        for (( c = 0; c < w; c++ )); do
            ch="${LOGO_WORD[$r]:c:1}"
            if [[ "$ch" == " " ]]; then line+=" "; continue; fi
            if [[ $CMODE == 0 ]]; then line+="$ch"; continue; fi
            if (( c < LOGO_LUA_W )); then
                if [[ $CMODE == 16 ]]; then esc=$'\e[94m'
                else
                    # blue → mauve over "LUA", leaning slightly with the row
                    t=$(( (c + r) * 500 / (LOGO_LUA_W + 4) )); grad "$t"; rgb_esc 38 "$GR" "$GG" "$GB"; esc=$REPLY
                fi
            else
                if [[ $CMODE == 16 ]]; then esc=$'\e[97m'
                else
                    # text colour #cdd6f4, a touch lighter towards the end
                    t=$(( (c - LOGO_LUA_W) * 100 / (w - LOGO_LUA_W) ))
                    rgb_esc 38 $(( 0xcd + (0xe6 - 0xcd) * t / 100 )) $(( 0xd6 + (0xe0 - 0xd6) * t / 100 )) $(( 0xf4 + (0xfa - 0xf4) * t / 100 )); esc=$REPLY
                fi
            fi
            [[ "$esc" != "$last" ]] && line+="$esc" && last="$esc"
            line+="$ch"
        done
        LOGO_CACHE_W+=("$BOLD$line$RST")
        # ── mark
        mark="" plain=""
        for (( c = 0; c < LOGO_MARK_W; c++ )); do
            if (( r == LOGO_PILL_ROW && c >= LOGO_PILL_COL && c < LOGO_PILL_COL + ${#LOGO_PILL} )); then
                pc=$(( c - LOGO_PILL_COL )); ch="${LOGO_PILL:pc:1}"; plain+="$ch"
                if [[ $CMODE == 0 ]]; then mark+="$ch"; continue; fi
                if (( pc == 0 || pc == ${#LOGO_PILL} - 1 )); then logo_fg 45475a 90; mark+="$REPLY$ch"; continue; fi
                if [[ $CMODE == 16 ]]; then mark+=$'\e[100m'; else hex_esc 48 45475a; mark+="$REPLY"; fi
                case "$ch" in
                    "●") logo_fg 89b4fa 94 ;; "•") logo_fg a6e3a1 92 ;; *) logo_fg cdd6f4 97 ;;
                esac
                mark+="$REPLY$ch"$'\e[49m'
                continue
            fi
            top="${LOGO_MARK_PX[r * 2]:c:1}" bot="${LOGO_MARK_PX[r * 2 + 1]:c:1}"
            if [[ $top == "#" && $bot == "#" ]]; then ch="█"
            elif [[ $top == "#" ]]; then ch="▀"
            elif [[ $bot == "#" ]]; then ch="▄"
            else ch=" "
            fi
            plain+="$ch"
            if [[ "$ch" == " " || $CMODE == 0 ]]; then mark+="$ch"; continue; fi
            if [[ $CMODE == 16 ]]; then
                if (( c + r < 8 )); then esc=$'\e[94m'; else esc=$'\e[95m'; fi
            else
                # the logo's diagonal gradient: blue top-left → pink bottom-right
                t=$(( (c * 2 + r * 4) * 1000 / (LOGO_MARK_W * 2 + 18) )); grad "$t"; rgb_esc 38 "$GR" "$GG" "$GB"; esc=$REPLY
            fi
            mark+="$esc$ch"
        done
        LOGO_CACHE+=("$BOLD$mark$RST   ${LOGO_CACHE_W[$r]}")
        LOGO+=("$plain   ${LOGO_WORD[$r]}")
    done
}

# ══════════════════════════════════════════════════════════════ terminal ══

TTY_FD=""
ROWS=24 COLS=80
RESIZED=1
STTY_SAVED=""
IN_TUI=0
SUDO_KEEPALIVE=""
JOB_PID=""

term_size() {
    local s
    s="$(stty size <&"$TTY_FD" 2>/dev/null)" || s=""
    if [[ "$s" =~ ^([0-9]+)\ ([0-9]+)$ ]]; then ROWS=${BASH_REMATCH[1]} COLS=${BASH_REMATCH[2]}
    else ROWS="$(tput lines 2>/dev/null || echo 24)" COLS="$(tput cols 2>/dev/null || echo 80)"
    fi
}

tui_enter() {
    STTY_SAVED="$(stty -g <&"$TTY_FD" 2>/dev/null)" || STTY_SAVED=""
    stty -echo -icanon <&"$TTY_FD" 2>/dev/null
    printf '\e[?1049h\e[?25l\e[?7l\e[H\e[2J'
    IN_TUI=1
}

tui_leave() {
    [[ $IN_TUI == 1 ]] || return 0
    IN_TUI=0
    printf '\e[0m\e[?7h\e[?25h\e[?1049l'
    [[ -n "$STTY_SAVED" ]] && stty "$STTY_SAVED" <&"$TTY_FD" 2>/dev/null
}

cleanup() {
    [[ -n "$SUDO_KEEPALIVE" ]] && kill "$SUDO_KEEPALIVE" 2>/dev/null
    tui_leave
}

ABORT=0
on_int() {
    if [[ -n "$JOB_PID" ]] && kill -0 "$JOB_PID" 2>/dev/null; then
        ABORT=1          # the progress loop stops the installer and reports it
    else
        cleanup
        printf '\nPrzerwano.\n'
        exit 130
    fi
}

# read_key <timeout>  -> KEY (up down left right enter space tab btab esc home end pgup pgdn or the char)
KEY=""
read_key() {
    local k="" rest=""
    KEY=""
    IFS= read -rsn1 -t "$1" -u "$TTY_FD" k || return 1
    case "$k" in
        "") KEY=enter ;;
        $'\r'|$'\n') KEY=enter ;;
        $'\e')
            if ! IFS= read -rsn1 -t 0.03 -u "$TTY_FD" rest; then KEY=esc; return 0; fi
            if [[ "$rest" == "[" || "$rest" == "O" ]]; then
                local seq="" c=""
                while IFS= read -rsn1 -t 0.03 -u "$TTY_FD" c; do
                    seq+="$c"
                    [[ "$c" =~ [A-Za-z~] ]] && break
                done
                case "$seq" in
                    A) KEY=up ;; B) KEY=down ;; C) KEY=right ;; D) KEY=left ;;
                    H|1~|7~) KEY=home ;; F|4~|8~) KEY=end ;; 5~) KEY=pgup ;; 6~) KEY=pgdn ;;
                    Z) KEY=btab ;; *) KEY="" ;;
                esac
            else
                KEY=esc
            fi ;;
        $'\t') KEY=tab ;;
        " ") KEY=space ;;
        *) KEY="$k" ;;
    esac
    case "$KEY" in k|K) KEY=up ;; j|J) KEY=down ;; h) KEY=left ;; l) KEY=right ;; esac
    return 0
}

# ═════════════════════════════════════════════════════════════ rysowanie ══

OUT=""
frame_begin() {
    OUT=$'\e[?2026h\e[0m\e[H\e[2J'
}
frame_end() {
    OUT+=$'\e[0m\e[?2026l'
    printf '%s' "$OUT"
}

# put <row> <col> <style> <text>   (text is plain: its length = its width)
put() {
    local r=$1 c=$2 st=$3 txt=$4 max
    (( r < 1 || r > ROWS || c > COLS )) && return 0
    max=$(( COLS - c + 1 ))
    (( ${#txt} > max )) && txt="${txt:0:max}"
    OUT+=$'\e['"$r;${c}H$st$txt$RST"
}
# putw <row> <col> <width> <style> <text>  – text clipped (with …) / padded to width
putw() {
    local w=$3 txt=$5
    if (( ${#txt} > w )); then txt="${txt:0:w-1}…"; fi
    printf -v txt '%-*s' "$w" "$txt"
    put "$1" "$2" "$4" "$txt"
}
rep() { local s=""; local i; for (( i = 0; i < $2; i++ )); do s+="$1"; done; REPLY=$s; }
center_col() { REPLY=$(( (COLS - $1) / 2 + 1 )); (( REPLY < 1 )) && REPLY=1; }

# Layout: header (logo, subtitle, system info) – panel – help line.
PX=1 PW=78 PI=1 IW=74 TOP=1 PTOP=10 BODY=11 UB=9 HELP_ROW=24 GAP=0
layout() {
    term_size
    PW=$(( COLS - 2 )); (( PW > 92 )) && PW=92
    PX=$(( (COLS - PW) / 2 + 1 ))
    PI=$(( PX + 3 )); IW=$(( PW - 6 ))
    GAP=0; (( ROWS >= 30 )) && GAP=1
    local header=$(( LOGO_H + 1 + GAP + 2 + 1 ))
    BODY=$(( ROWS - header - 2 - 2 )); (( BODY > 15 )) && BODY=15
    UB=$(( BODY - 2 ))      # usable body rows: one blank row of padding above and below
    local total=$(( header + BODY + 2 + 2 ))
    TOP=$(( (ROWS - total) / 2 + 1 )); (( TOP < 1 )) && TOP=1
    PTOP=$(( TOP + header ))
    HELP_ROW=$(( PTOP + BODY + 3 ))
}
too_small() { (( COLS < 80 || ROWS < 24 )); }

draw_header() {
    local r col
    # mark + word from 100 columns, the word alone below that
    if (( COLS >= 100 )); then
        center_col "$LOGO_FW"; col=$REPLY
        for r in "${!LOGO_CACHE[@]}"; do OUT+=$'\e['"$(( TOP + r ));${col}H${LOGO_CACHE[$r]}"; done
    else
        center_col "$LOGO_WW"; col=$REPLY
        for r in "${!LOGO_CACHE_W[@]}"; do OUT+=$'\e['"$(( TOP + r ));${col}H${LOGO_CACHE_W[$r]}"; done
    fi
    # Dynamic Island shell dla Hyprlanda · arch/pacman · wsparcie: Eksperymentalne
    local sub="Dynamic Island shell dla Hyprlanda" sub2 badge="$DISTRO_SUPPORT_LABEL" bst
    sub2="$DISTRO_FAMILY${DISTRO_PM:+/$DISTRO_PM}"; [[ $DISTRO_FAMILY == unknown ]] && sub2="nieznana dystrybucja"
    case "$DISTRO_SUPPORT" in
        full) bst="$BOLD${FG[green]}" ;; experimental) bst="$BOLD${FG[yellow]}" ;; *) bst="$BOLD${FG[red]}" ;;
    esac
    local row=$(( TOP + LOGO_H + 1 + GAP )) w3="wsparcie: "
    center_col $(( ${#sub} + 3 + ${#sub2} + 3 + ${#w3} + ${#badge} )); col=$REPLY
    put "$row" "$col" "${FG[text]}" "$sub"
    put "$row" $(( col + ${#sub} )) "${FG[faint]}" " · "
    col=$(( col + ${#sub} + 3 ))
    put "$row" "$col" "${FG[sub]}" "$sub2"
    put "$row" $(( col + ${#sub2} )) "${FG[faint]}" " · "
    col=$(( col + ${#sub2} + 3 ))
    put "$row" "$col" "${FG[dim]}" "$w3"
    put "$row" $(( col + ${#w3} )) "$bst" "$badge"
    # system info: ● Ubuntu 26.04 LTS   ● Hyprland 0.53.3   ○ Quickshell: brak
    local -a txt=() sty=()
    local os="$SYS_OS"; (( ${#os} > 34 )) && os="${os:0:33}…"
    txt+=("$os"); sty+=("${FG[blue]}")
    if [[ -n "$SYS_HYPR" ]]; then txt+=("Hyprland $SYS_HYPR"); sty+=("${FG[green]}")
    else txt+=("Hyprland: brak"); sty+=("${FG[yellow]}"); fi
    if [[ -n "$SYS_QS" ]]; then txt+=("Quickshell $SYS_QS"); sty+=("${FG[green]}")
    else txt+=("Quickshell: brak"); sty+=("${FG[faint]}"); fi
    local i len=0
    for i in "${!txt[@]}"; do len=$(( len + ${#txt[$i]} + 2 )); done
    len=$(( len + 3 * (${#txt[@]} - 1) ))
    center_col "$len"; col=$REPLY; row=$(( row + 1 ))
    for i in "${!txt[@]}"; do
        local dot="●"; [[ "${txt[$i]}" == *": brak" ]] && dot="○"
        put "$row" "$col" "${sty[$i]}" "$dot"
        put "$row" $(( col + 2 )) "${FG[sub]}" "${txt[$i]}"
        col=$(( col + ${#txt[$i]} + 2 + 3 ))
    done
}

# draw_panel <title> [border-style] [title-style] [right badge]
draw_panel() {
    local title=" $1 " bst="${2:-${FG[line]}}" tst="${3:-$BOLD${FG[blue]}}" badge="${4:-}"
    local r
    rep "─" $(( PW - 4 - ${#title} )); local fill=$REPLY
    put "$PTOP" "$PX" "$bst" "╭─"
    put "$PTOP" $(( PX + 2 )) "$tst" "$title"
    put "$PTOP" $(( PX + 2 + ${#title} )) "$bst" "$fill─╮"
    for (( r = 1; r <= BODY; r++ )); do
        put $(( PTOP + r )) "$PX" "$bst" "│"
        put $(( PTOP + r )) $(( PX + PW - 1 )) "$bst" "│"
    done
    rep "─" $(( PW - 2 )); fill=$REPLY
    put $(( PTOP + BODY + 1 )) "$PX" "$bst" "╰$fill╯"
    if [[ -z "$badge" && $DEMO == 1 ]]; then badge="symulacja · nic nie zostanie zmienione"; fi
    if [[ -n "$badge" ]]; then
        put $(( PTOP + BODY + 1 )) $(( PX + PW - ${#badge} - 5 )) "${FG[yellow]}" " $badge "
    fi
}
# usable body row (0-based, 0..UB-1) -> screen row
brow() { REPLY=$(( PTOP + 2 + $1 )); }

# draw_help "key" "desc" "key" "desc" ...
draw_help() {
    local -a a=("$@")
    local i len=0 col
    for (( i = 0; i < ${#a[@]}; i += 2 )); do len=$(( len + ${#a[i]} + 1 + ${#a[i+1]} + 3 )); done
    len=$(( len - 3 ))
    center_col "$len"; col=$REPLY
    for (( i = 0; i < ${#a[@]}; i += 2 )); do
        put "$HELP_ROW" "$col" "$BOLD${FG[sub]}" "${a[i]}"
        col=$(( col + ${#a[i]} + 1 ))
        put "$HELP_ROW" "$col" "${FG[dim]}" "${a[i+1]}"
        col=$(( col + ${#a[i+1]} ))
        (( i + 2 < ${#a[@]} )) && put "$HELP_ROW" "$col" "${FG[faint]}" " · "
        col=$(( col + 3 ))
    done
}

# put_rich <row> <col> "plain|highlighted|plain|…"
put_rich() {
    local y=$1 x=$2 seg i=0
    local -a parts=()
    IFS='|' read -r -a parts <<<"$3"
    for seg in "${parts[@]}"; do
        if (( i % 2 )); then put "$y" "$x" "$BOLD${FG[blue]}" "$seg"; else put "$y" "$x" "${FG[text]}" "$seg"; fi
        x=$(( x + ${#seg} )); i=$(( i + 1 ))
    done
}

# selection bar across the panel interior on body row $1, from column $2 for width $3
sel_bar() {
    local w=${3:-$(( PW - 4 ))} c=${2:-$(( PX + 2 ))} s
    brow "$1"
    printf -v s '%*s' "$w" ""
    put "$REPLY" "$c" "${BG[sel]}" "$s"
    put "$REPLY" "$c" "${BG[sel]}${FG[blue]}" "▌"
}

draw_too_small() {
    frame_begin
    local m1="Terminal jest za mały: ${COLS}×${ROWS}" m2="luashell potrzebuje co najmniej 80×24 – powiększ okno" m3="q – wyjście"
    local r=$(( ROWS / 2 - 1 ))
    center_col ${#m1}; put "$r" "$REPLY" "$BOLD${FG[yellow]}" "$m1"
    center_col ${#m2}; put $(( r + 1 )) "$REPLY" "${FG[sub]}" "$m2"
    center_col ${#m3}; put $(( r + 3 )) "$REPLY" "${FG[dim]}" "$m3"
    frame_end
}

FLASH="" FLASH_ST=""
flash() { FLASH="$1"; FLASH_ST="${2:-${FG[yellow]}}"; }

# button <row> <col> <label> <focused> [danger]
button() {
    local st
    if [[ "$4" == 1 ]]; then
        if [[ "${5:-0}" == 1 ]]; then st="$BOLD${BG[red]}${FG[base]}"; else st="$BOLD${BG[blue]}${FG[base]}"; fi
        [[ $CMODE == 0 ]] && st=$'\e[7m\e[1m'
    else
        st="${BG[sel]}${FG[sub]}"
        [[ $CMODE == 0 ]] && st=""
    fi
    put "$1" "$2" "$st" "  $3  "
}
# buttons <body-row> <focused-index> <danger-index|-1> label...
buttons() {
    local row=$1 foc=$2 danger=$3; shift 3
    local -a l=("$@")
    local i len=0 col
    for i in "${!l[@]}"; do len=$(( len + ${#l[$i]} + 4 + 2 )); done
    len=$(( len - 2 ))
    col=$(( PX + (PW - len) / 2 ))
    brow "$row"
    for i in "${!l[@]}"; do
        button "$REPLY" "$col" "${l[$i]}" $(( i == foc ? 1 : 0 )) $(( i == danger ? 1 : 0 ))
        col=$(( col + ${#l[$i]} + 6 ))
    done
}

# ═══════════════════════════════════════════════════════════════ ekrany ══

SCREEN=menu
MENU_I=0 COMP_I=0 OPT_I=0 OPT_COL=0 THEME_TOP=0 SUM_I=0 UN_I=1 UN_PURGE=0
MENU_LABEL=("Zainstaluj" "Zaktualizuj" "Odinstaluj" "Wyjdź")
MENU_DESC=(
    "wybierz komponenty i opcje, potem instalacja"
    "git pull i ponowne skopiowanie konfiguracji"
    "usuń konfigurację i dołączenia (uninstall.sh)"
    "zamknij instalator"
)

menu_enabled() { [[ $1 != 1 || $IS_GIT == 1 || $DEMO == 1 ]]; }

draw_menu() {
    draw_panel "luashell · instalator"
    local i r
    for i in "${!MENU_LABEL[@]}"; do
        r=$i
        local lst="${FG[text]}" dst="${FG[dim]}" desc="${MENU_DESC[$i]}"
        if ! menu_enabled "$i"; then lst="${FG[faint]}"; dst="${FG[faint]}"; desc="niedostępne – to nie jest repozytorium git"; fi
        brow "$r"; local y=$REPLY
        if (( i == MENU_I )); then
            sel_bar "$r"
            put "$y" "$PI" "${BG[sel]}$BOLD${FG[blue]}" "❯"
            lst="${BG[sel]}$BOLD${FG[text]}"; dst="${BG[sel]}${FG[sub]}"
        fi
        put "$y" $(( PI + 2 )) "$lst" "${MENU_LABEL[$i]}"
        put "$y" $(( PI + 18 )) "$dst" "${desc:0:IW-18}"
    done
    brow 5; local y=$REPLY
    if [[ $INSTALLED == 1 ]]; then
        put "$y" "$PI" "${FG[green]}" "●"
        put "$y" $(( PI + 2 )) "${FG[sub]}" "luashell jest już zainstalowany – Zainstaluj zaktualizuje pliki"
    elif [[ $INSTALLED == 2 ]]; then
        put "$y" "$PI" "${FG[yellow]}" "●"
        put "$y" $(( PI + 2 )) "${FG[sub]}" "Znaleziono hyprshell (stara nazwa) – instalacja przeniesie ustawienia"
    else
        put "$y" "$PI" "${FG[faint]}" "○"
        put "$y" $(( PI + 2 )) "${FG[sub]}" "luashell nie jest jeszcze zainstalowany"
    fi
    if (( UB >= 9 )); then
        brow 7; put "$REPLY" "$PI" "${FG[dim]}" "Wyspa (Dynamic Island) · launcher · powiadomienia · OSD · zasilanie"
        brow 8; put "$REPLY" "$PI" "${FG[dim]}" "14 motywów · animowane tapety · panel boczny · odtwarzacz · dock"
    fi
    if (( UB >= 11 )); then
        brow 10; put "$REPLY" "$PI" "${FG[faint]}" "źródła: ${REPO_DIR/#$HOME/\~}"
    fi
    draw_help "↑↓" "wybór" "enter" "zatwierdź" "q" "wyjście"
}

key_menu() {
    case "$KEY" in
        up) MENU_I=$(( (MENU_I + 3) % 4 )); menu_enabled "$MENU_I" || MENU_I=$(( (MENU_I + 3) % 4 )) ;;
        down) MENU_I=$(( (MENU_I + 1) % 4 )); menu_enabled "$MENU_I" || MENU_I=$(( (MENU_I + 1) % 4 )) ;;
        1|2|3|4) MENU_I=$(( KEY - 1 )); menu_enabled "$MENU_I" && KEY=enter && key_menu ;;
        enter|space)
            case $MENU_I in
                0) SCREEN=components ;;
                1) start_update ;;
                2) SCREEN=uninstall; UN_I=2 ;;
                3) QUIT=1 ;;
            esac ;;
        q|Q|esc) QUIT=1 ;;
    esac
}

comp_toggle() {
    local i=$1
    if (( MANUAL && (i == C_DEPS || i == C_QS) )); then
        flash "Na tej dystrybucji pakiety instalujesz ręcznie – zob. README."
        return 0
    fi
    if (( i == C_HYPRPKG && COMP_ON[i] == 0 )) && [[ $DISTRO_HYPR_SRC != official && $DISTRO_HYPR_SRC != backports && $DISTRO_HYPR_SRC != copr ]]; then
        flash "Hyprlanda nie ma w repozytoriach $DISTRO_NAME – instrukcja w README."
        return 0
    fi
    COMP_ON[i]=$(( 1 - COMP_ON[i] ))
    if (( (i == C_QS || i == C_HYPRPKG) && COMP_ON[i] == 1 && COMP_ON[C_DEPS] == 0 )); then
        COMP_ON[C_DEPS]=1; flash "${COMP_LABEL[$i]} wymaga zależności ($PM) – zaznaczono też \"Zależności\"."
    elif (( i == C_DEPS && COMP_ON[C_DEPS] == 0 )); then
        local off=""
        (( COMP_ON[C_QS] )) && COMP_ON[C_QS]=0 && off="Quickshell"
        if (( C_HYPRPKG >= 0 && COMP_ON[C_HYPRPKG] )); then COMP_ON[C_HYPRPKG]=0; off="${off:+$off i }Hyprland"; fi
        [[ -z "$off" ]] || flash "Bez zależności ($PM) nie da się zainstalować: $off – odznaczono."
    fi
}

comp_desc() {
    local i=$1
    REPLY="${COMP_DESC[$i]}"
    if (( i == C_QS )) && [[ -n "$SYS_QS" ]]; then REPLY="już zainstalowany ($SYS_QS) – zostanie pominięty"; fi
}

draw_components() {
    draw_panel "1/3 · Co zainstalować?"
    local i r box bst lst dst n=0
    for i in "${!COMP_LABEL[@]}"; do
        r=$i
        (( COMP_ON[i] )) && n=$(( n + 1 ))
        if (( COMP_ON[i] )); then box="[✓]"; bst="$BOLD${FG[green]}"; lst="${FG[text]}"
        else box="[ ]"; bst="${FG[faint]}"; lst="${FG[sub]}"; fi
        dst="${FG[dim]}"
        comp_desc "$i"; local desc=$REPLY
        brow "$r"; local y=$REPLY
        if (( i == COMP_I )); then
            sel_bar "$r"
            bst="${BG[sel]}$bst"; lst="${BG[sel]}$BOLD${FG[text]}"; dst="${BG[sel]}${FG[sub]}"
            put "$y" "$PI" "${BG[sel]}$BOLD${FG[blue]}" "❯"
        fi
        put "$y" $(( PI + 2 )) "$bst" "$box"
        put "$y" $(( PI + 6 )) "$lst" "${COMP_LABEL[$i]}"
        local dc=$(( PI + 31 ))
        putw "$y" "$dc" $(( PX + PW - 3 - dc )) "$dst" "$desc"
    done
    brow $(( UB - 1 ))
    if [[ -n "$FLASH" ]]; then
        put "$REPLY" "$PI" "$FLASH_ST" "${FLASH:0:IW}"
    else
        put "$REPLY" "$PI" "${FG[dim]}" "Zaznaczono $n z ${#COMP_LABEL[@]}"
        local hint="sudo będzie potrzebne dla $PM"
        (( COMP_ON[C_DEPS] )) || hint="bez sudo – tylko pliki w katalogu domowym"
        put "$REPLY" $(( PI + 17 )) "${FG[faint]}" "· $hint"
    fi
    draw_help "↑↓" "ruch" "spacja" "zaznacz" "a" "wszystko" "enter" "dalej" "esc" "wstecz"
}

key_components() {
    local n=${#COMP_LABEL[@]} i any=0
    FLASH=""
    case "$KEY" in
        up) COMP_I=$(( (COMP_I + n - 1) % n )) ;;
        down|tab) COMP_I=$(( (COMP_I + 1) % n )) ;;
        home) COMP_I=0 ;; end) COMP_I=$(( n - 1 )) ;;
        space|x) comp_toggle "$COMP_I" ;;
        a|A)
            for i in "${!COMP_ON[@]}"; do (( COMP_ON[i] )) || any=1; done
            for i in "${!COMP_ON[@]}"; do COMP_ON[i]=$any; done
            if (( MANUAL )); then COMP_ON[C_DEPS]=0; COMP_ON[C_QS]=0; fi
            if (( C_HYPRPKG >= 0 )) && [[ $DISTRO_HYPR_SRC != official && $DISTRO_HYPR_SRC != backports && $DISTRO_HYPR_SRC != copr ]]; then
                COMP_ON[C_HYPRPKG]=0
            fi ;;
        enter|right)
            for i in "${!COMP_ON[@]}"; do (( COMP_ON[i] )) && any=1; done
            if (( any )); then SCREEN=options; else flash "Zaznacz co najmniej jeden element." "${FG[red]}"; fi ;;
        esc|left|backspace) SCREEN=menu ;;
        q|Q) QUIT=1 ;;
    esac
}

# Options: left column = radio groups, right column = theme list.
draw_options() {
    draw_panel "2/3 · Opcje"
    local lc=$PI lw=33 rc=$(( PI + 35 ))
    local rw=$(( PX + PW - 3 - rc ))
    local qs_off=0; (( COMP_ON[C_QS] )) || qs_off=1

    brow 0; local y0=$REPLY
    put "$y0" "$lc" "$BOLD${FG[mauve]}" "Źródło Quickshell"
    (( qs_off )) && put "$y0" $(( lc + 18 )) "${FG[faint]}" "(nie dotyczy)"
    brow 4; put "$REPLY" "$lc" "$BOLD${FG[mauve]}" "Styl paska"
    put "$y0" "$rc" "$BOLD${FG[mauve]}" "Motyw startowy"

    local -a lab=("Auto (pakiet, jeśli jest)" "Zawsze ze źródeł" "Wyspa (Dynamic Island)" "Płaski (od krawędzi)")
    local -a rows=(1 2 5 6)
    local i on foc st mst y
    for i in 0 1 2 3; do
        if (( i < 2 )); then on=$(( QS_SRC == i )); else on=$(( BAR == i - 2 )); fi
        foc=$(( OPT_COL == 0 && OPT_I == i ))
        brow "${rows[$i]}"; y=$REPLY
        st="${FG[text]}"; mst="${FG[faint]}"
        (( on )) && mst="${FG[blue]}"
        if (( i < 2 && qs_off )); then st="${FG[faint]}"; mst="${FG[faint]}"; fi
        if (( foc )); then
            sel_bar "${rows[$i]}" $(( lc - 1 )) "$lw"
            st="${BG[sel]}$BOLD${FG[text]}"; mst="${BG[sel]}$mst"
        fi
        if (( on )); then put "$y" $(( lc + 1 )) "$mst" "●"; else put "$y" $(( lc + 1 )) "$mst" "○"; fi
        put "$y" $(( lc + 3 )) "$st" "${lab[$i]}"
    done
    if (( UB >= 10 )); then
        brow $(( UB - 2 )); put "$REPLY" "$lc" "${FG[faint]}" "Później: SUPER+, – ustawienia,"
        brow $(( UB - 1 )); put "$REPLY" "$lc" "${FG[faint]}" "SUPER+T – motywy"
    else
        brow $(( UB - 1 )); put "$REPLY" "$lc" "${FG[faint]}" "Później: SUPER+, / SUPER+T"
    fi

    # theme list (scrolls), with a small palette chip per theme
    local vis=$(( UB - 1 )) n=${#THEME_IDS[@]}
    (( vis > n )) && vis=$n
    local cur=$THEME_TOP
    local fi_=$(( OPT_COL == 1 ? OPT_I : THEME ))
    (( fi_ < cur )) && cur=$fi_
    (( fi_ >= cur + vis )) && cur=$(( fi_ - vis + 1 ))
    THEME_TOP=$cur
    local pos="$(( fi_ + 1 ))/$n"
    put "$y0" $(( rc + rw - ${#pos} )) "${FG[dim]}" "$pos"
    local k t h
    for (( k = 0; k < vis; k++ )); do
        t=$(( cur + k ))
        brow $(( 1 + k )); y=$REPLY
        on=$(( t == THEME )); foc=$(( OPT_COL == 1 && OPT_I == t ))
        st="${FG[text]}"; mst="${FG[faint]}"
        if (( on )); then mst="${FG[blue]}"; st="$BOLD${FG[text]}"; fi
        if (( foc )); then
            sel_bar $(( 1 + k )) $(( rc - 1 )) $(( rw + 1 ))
            st="${BG[sel]}$BOLD${FG[text]}"; mst="${BG[sel]}$mst"
        fi
        if (( on )); then put "$y" $(( rc + 1 )) "$mst" "●"; else put "$y" $(( rc + 1 )) "$mst" "○"; fi
        put "$y" $(( rc + 3 )) "$st" "${THEME_NAMES[$t]:0:21}"
        if [[ $CMODE == 24 || $CMODE == 256 ]]; then
            local -a sw=()
            read -r -a sw <<<"${THEME_SW[$t]}"
            local cx=$(( rc + rw - 11 )) bgc
            [[ ${#sw[0]} == 6 ]] || continue
            hex_esc 48 "${sw[0]}"; bgc=$REPLY
            put "$y" "$cx" "$bgc" "           "
            local j=0
            for h in "${sw[@]:3:5}"; do
                [[ ${#h} == 6 ]] || continue
                hex_esc 38 "$h"
                put "$y" $(( cx + 1 + j * 2 )) "$bgc$REPLY" "●"
                j=$(( j + 1 ))
            done
        fi
    done

    draw_help "↑↓" "ruch" "←→/tab" "kolumna" "spacja" "wybierz" "enter" "dalej" "esc" "wstecz"
}

key_options() {
    local n=${#THEME_IDS[@]}
    case "$KEY" in
        tab|btab)
            if (( OPT_COL == 0 )); then OPT_COL=1; OPT_I=$THEME; else OPT_COL=0; OPT_I=0; (( COMP_ON[C_QS] )) || OPT_I=2; fi ;;
        right) if (( OPT_COL == 0 )); then OPT_COL=1; OPT_I=$THEME; fi ;;
        left) if (( OPT_COL == 1 )); then OPT_COL=0; OPT_I=2; (( COMP_ON[C_QS] )) && OPT_I=0; else SCREEN=components; fi ;;
        up)
            if (( OPT_COL == 0 )); then
                OPT_I=$(( OPT_I > 0 ? OPT_I - 1 : 0 ))
                (( OPT_I < 2 && ! COMP_ON[C_QS] )) && OPT_I=2
            else OPT_I=$(( OPT_I > 0 ? OPT_I - 1 : 0 )); fi ;;
        down)
            if (( OPT_COL == 0 )); then OPT_I=$(( OPT_I < 3 ? OPT_I + 1 : 3 ))
            else OPT_I=$(( OPT_I < n - 1 ? OPT_I + 1 : n - 1 )); fi ;;
        home) (( OPT_COL == 1 )) && OPT_I=0 ;;
        end) (( OPT_COL == 1 )) && OPT_I=$(( n - 1 )) ;;
        pgup) (( OPT_COL == 1 )) && OPT_I=$(( OPT_I > 5 ? OPT_I - 5 : 0 )) ;;
        pgdn) (( OPT_COL == 1 )) && OPT_I=$(( OPT_I + 5 < n ? OPT_I + 5 : n - 1 )) ;;
        space|x)
            if (( OPT_COL == 1 )); then THEME=$OPT_I
            elif (( OPT_I < 2 )); then QS_SRC=$OPT_I
            else BAR=$(( OPT_I - 2 )); fi ;;
        enter) SCREEN=summary; SUM_I=0 ;;
        esc|backspace) SCREEN=components ;;
        q|Q) QUIT=1 ;;
    esac
}

# --------------------------------------------------------------- mapping --
ARGS=()
build_args() {
    ARGS=(--yes)
    (( DEMO )) && ARGS+=(--dry-run)
    if (( ! COMP_ON[C_DEPS] )); then ARGS+=(--no-apt)
    elif (( ! COMP_ON[C_QS] )); then ARGS+=(--no-build)
    elif (( QS_SRC == 1 )); then ARGS+=(--from-source)
    fi
    (( COMP_ON[C_FONTS] )) || ARGS+=(--no-fonts)
    (( COMP_ON[C_CONFIG] )) || ARGS+=(--no-config)
    (( COMP_ON[C_WALLS] )) || ARGS+=(--no-wallpapers)
    (( COMP_ON[C_HYPR] )) && ARGS+=(--hypr-config)
    if (( C_HYPRPKG >= 0 && COMP_ON[C_DEPS] )); then
        if (( COMP_ON[C_HYPRPKG] )); then ARGS+=(--with-hyprland); else ARGS+=(--without-hyprland); fi
    fi
    (( BAR != BAR0 )) && ARGS+=(--bar-style "$( (( BAR )) && echo flat || echo island)")
    (( THEME != THEME0 )) && ARGS+=(--theme "${THEME_IDS[$THEME]}")
    return 0
}

STEPS=() STEPS_SHORT=() TAGS=()
build_steps() {
    STEPS=() STEPS_SHORT=() TAGS=()
    local a b c
    if (( COMP_ON[C_DEPS] )); then
        # the per-distribution command, short enough for the two-column layout (80×24)
        case "$DISTRO_PM" in
            apt) a="sudo apt-get install -y …" ;;
            pacman) a="sudo pacman -Syu --needed …" ;;
            dnf) a="sudo dnf install -y …" ;;
            zypper) a="sudo zypper -n install …" ;;
            xbps) a="sudo xbps-install -Sy …" ;;
            *) a="Zależności ($PM, sudo)" ;;
        esac
        STEPS_SHORT+=("$a"); TAGS+=("Zależności")
    fi
    if (( C_HYPRPKG >= 0 && COMP_ON[C_HYPRPKG] )); then
        STEPS_SHORT+=("Hyprland ($( [[ $DISTRO_HYPR_SRC == copr ]] && echo COPR || echo "$PM"))"); TAGS+=("Pakiet Hyprland")
    fi
    if (( COMP_ON[C_QS] )); then
        if [[ -n "$SYS_QS" ]]; then a="Quickshell: już jest"
        elif (( QS_SRC == 1 || ! QS_APT )); then a="Quickshell: build ze źródeł"
        elif [[ $DISTRO_QS_EXPECT == copr ]]; then a="Quickshell: COPR"
        else a="Quickshell: pakiet $PM"; fi
        STEPS_SHORT+=("$a"); TAGS+=("Quickshell")
    fi
    (( COMP_ON[C_FONTS] )) && STEPS_SHORT+=("JetBrainsMono Nerd Font") && TAGS+=("Czcionki")
    (( COMP_ON[C_CONFIG] )) && STEPS_SHORT+=("Konfiguracja powłoki") && TAGS+=("Konfiguracja")
    (( COMP_ON[C_WALLS] )) && STEPS_SHORT+=("Domyślne tapety") && TAGS+=("Tapety")
    b=""; c=""
    (( BAR != BAR0 )) && b="pasek $( (( BAR )) && echo płaski || echo wyspa)"
    (( THEME != THEME0 )) && c="${THEME_NAMES[$THEME]}"
    if [[ -n "$b$c" ]]; then
        a="$b${b:+${c:+, }}$c"; STEPS_SHORT+=("${a^}"); TAGS+=("Ustawienia")
    fi
    (( COMP_ON[C_HYPR] )) && STEPS_SHORT+=("Dołączenie do hyprland.conf") && TAGS+=("Hyprland")
    if (( COMP_ON[C_DEPS] )); then
        distro_install_cmdline
        STEPS+=("Zależności: $REPLY …")
    fi
    if (( C_HYPRPKG >= 0 && COMP_ON[C_HYPRPKG] )); then
        case "$DISTRO_HYPR_SRC" in
            copr) STEPS+=("Hyprland: sudo dnf copr enable $HYPR_COPR + pakiet") ;;
            backports) STEPS+=("Hyprland: pakiet z $DISTRO_APT_TARGET") ;;
            *) STEPS+=("Hyprland: pakiet hyprland ($PM)") ;;
        esac
    fi
    if (( COMP_ON[C_QS] )); then
        if [[ -n "$SYS_QS" ]]; then STEPS+=("Quickshell: już jest ($SYS_QS) – pominięty")
        elif (( QS_SRC == 1 || ! QS_APT )); then STEPS+=("Quickshell: build ze źródeł (~10–15 min)")
        elif [[ $DISTRO_QS_EXPECT == copr ]]; then STEPS+=("Quickshell: COPR $QS_COPR (pytanie o zgodę)")
        elif [[ -n "$DISTRO_APT_TARGET" ]]; then STEPS+=("Quickshell: pakiet z $DISTRO_APT_TARGET")
        else STEPS+=("Quickshell: pakiet quickshell ($PM)"); fi
    fi
    (( COMP_ON[C_FONTS] )) && STEPS+=("Pobranie JetBrainsMono Nerd Font")
    (( COMP_ON[C_CONFIG] )) && STEPS+=("Konfiguracja → ~/.config/quickshell/luashell")
    (( COMP_ON[C_WALLS] )) && STEPS+=("Domyślne tapety → ~/Pictures/Wallpapers")
    local p=""
    (( BAR != BAR0 )) && p="pasek: $( (( BAR )) && echo płaski || echo wyspa)"
    (( THEME != THEME0 )) && p="${p:+$p · }motyw: ${THEME_NAMES[$THEME]}"
    [[ -n "$p" ]] && STEPS+=("Ustawienia – $p")
    (( COMP_ON[C_HYPR] )) && STEPS+=("Dołączenie do hyprland.conf/.lua (z kopią)")
    return 0
}

# expected number of "==>" steps printed by install.sh (for the progress bar)
expected_steps() {
    local n=0
    if (( COMP_ON[C_DEPS] )); then
        n=2
        if (( COMP_ON[C_QS] )) && [[ -z "$SYS_QS" ]] && (( QS_SRC == 1 || ! QS_APT )); then n=3; fi
    fi
    (( COMP_ON[C_FONTS] )) && n=$(( n + 1 ))
    (( COMP_ON[C_CONFIG] )) && n=$(( n + 1 ))
    (( COMP_ON[C_WALLS] )) && n=$(( n + 1 ))
    (( BAR != BAR0 || THEME != THEME0 )) && n=$(( n + 1 ))
    (( COMP_ON[C_HYPR] )) && n=$(( n + 1 ))
    REPLY=$n
}

draw_summary() {
    draw_panel "3/3 · Podsumowanie"
    build_steps; build_args
    # command lines (wrapped)
    local -a cmd=() ; local line="\$ ./install.sh" a
    local cw=$(( IW - 2 ))
    for a in "${ARGS[@]}"; do
        if (( ${#line} + 1 + ${#a} > cw )); then cmd+=("$line"); line="    $a"; else line+=" $a"; fi
    done
    cmd+=("$line")
    local ns=${#STEPS[@]} nc=${#cmd[@]} cols=1 per
    (( 1 + ns + nc + 1 > UB )) && cols=2
    per=$(( (ns + cols - 1) / cols ))
    # spare rows: first a blank row above the buttons (last row), then the "Polecenie:" label, then a blank row before it
    local spare=$(( UB - (1 + per + nc + 1) )) label_row=0 gap1=0
    (( spare >= 2 )) && label_row=1
    (( spare >= 3 )) && gap1=1
    local r=0
    brow $r; put "$REPLY" "$PI" "$BOLD${FG[mauve]}" "Zostaną wykonane kroki:"; r=$(( r + 1 ))
    local i colw=$(( IW / cols )) x y
    local -a list=("${STEPS[@]}")
    (( cols > 1 )) && list=("${STEPS_SHORT[@]}")
    for i in "${!list[@]}"; do
        x=$(( PI + (i / per) * colw )); brow $(( r + i % per )); y=$REPLY
        put "$y" "$x" "${FG[blue]}" "$(( i + 1 ))."
        putw "$y" $(( x + 3 )) $(( colw - 5 )) "${FG[text]}" "${list[$i]}"
    done
    r=$(( r + per + gap1 ))
    if (( label_row )); then brow $r; put "$REPLY" "$PI" "$BOLD${FG[mauve]}" "Polecenie:"; r=$(( r + 1 )); fi
    for line in "${cmd[@]}"; do
        brow $r; put "$REPLY" $(( PI + 1 )) "${FG[green]}" "$line"; r=$(( r + 1 ))
    done
    local label="Instaluj"; (( DEMO )) && label="Instaluj (symulacja)"
    buttons $(( UB - 1 )) "$SUM_I" -1 "$label" "Wstecz" "Anuluj"
    draw_help "←→" "przycisk" "enter" "wybierz" "esc" "wstecz" "q" "wyjście"
}

key_summary() {
    case "$KEY" in
        left|btab|up) SUM_I=$(( (SUM_I + 2) % 3 )) ;;
        right|tab|down) SUM_I=$(( (SUM_I + 1) % 3 )) ;;
        i|I) SUM_I=0; start_install ;;
        enter|space)
            case $SUM_I in
                0) start_install ;;
                1) SCREEN=options ;;
                2) SCREEN=menu ;;
            esac ;;
        esc|backspace) SCREEN=options ;;
        q|Q) QUIT=1 ;;
    esac
}

draw_uninstall() {
    draw_panel "Odinstaluj luashell" "${FG[line]}" "$BOLD${FG[red]}"
    local r=0
    brow $r; put "$REPLY" "$PI" "$BOLD${FG[text]}" "Zostanie usunięte:"; r=$(( r + 1 ))
    local -a items=("~/.config/quickshell/luashell (konfiguracja powłoki)"
        "dołączenie luashell z hyprland.conf / hyprland.lua (z kopią)"
        "~/.config/hypr/luashell.conf, .lua, luashell-settings.conf/.lua"
        "dopiski luashell w kitty.conf / foot.ini / .bashrc / .zshrc")
    local it
    for it in "${items[@]}"; do brow $r; put "$REPLY" "$PI" "${FG[red]}" "−"; put "$REPLY" $(( PI + 2 )) "${FG[sub]}" "$it"; r=$(( r + 1 )); done
    r=$(( r + 1 ))
    brow $r; local y=$REPLY
    local bst="${FG[faint]}" box="[ ]"; (( UN_PURGE )) && bst="$BOLD${FG[red]}" && box="[✓]"
    local lst="${FG[text]}"
    if (( UN_I == 0 )); then sel_bar "$r"; bst="${BG[sel]}$bst"; lst="${BG[sel]}$BOLD${FG[text]}"; put "$y" "$PI" "${BG[sel]}$BOLD${FG[blue]}" "❯"; fi
    put "$y" $(( PI + 2 )) "$bst" "$box"
    put "$y" $(( PI + 6 )) "$lst" "Usuń też Quickshell (build z install.sh lub pakiet)"
    r=$(( r + 1 ))
    brow $r; put "$REPLY" $(( PI + 6 )) "${FG[dim]}" "Pakiety systemowe, czcionki i tapety zostaną."
    buttons $(( UB - 1 )) $(( UN_I - 1 )) 0 "Odinstaluj" "Anuluj"
    draw_help "↑↓/tab" "ruch" "spacja" "zaznacz" "enter" "wybierz" "esc" "wstecz"
}

key_uninstall() {
    case "$KEY" in
        up|btab) UN_I=$(( (UN_I + 2) % 3 )) ;;
        down|tab) UN_I=$(( (UN_I + 1) % 3 )) ;;
        left) (( UN_I == 2 )) && UN_I=1 ;;
        right) (( UN_I == 1 )) && UN_I=2 ;;
        space) if (( UN_I == 0 )); then UN_PURGE=$(( 1 - UN_PURGE )); else KEY=enter; key_uninstall; fi ;;
        enter)
            case $UN_I in
                0) UN_PURGE=$(( 1 - UN_PURGE )) ;;
                1) start_uninstall ;;
                2) SCREEN=menu ;;
            esac ;;
        esc|backspace) SCREEN=menu ;;
        q|Q) QUIT=1 ;;
    esac
}

# ═══════════════════════════════════════════════════════ uruchamianie zadań ══

SUDO_ERR=""
JOB_KIND=install JOB_TITLE="" JOB_TOTAL=1 JOB_RC=0 JOB_START=0 JOB_NEEDS_SUDO=0
SPIN=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)

# Ask for the sudo password once, inside the TUI, and keep the timestamp fresh.
ensure_sudo() {
    (( DEMO )) && return 0
    command -v sudo >/dev/null 2>&1 || return 0
    if sudo -n true 2>/dev/null; then sudo_keepalive; return 0; fi
    frame_begin; draw_header
    draw_panel "Uprawnienia administratora"
    brow 0; put "$REPLY" "$PI" "${FG[text]}" "Instalator użyje sudo do $PM (i instalacji Quickshell)."
    brow 1; put "$REPLY" "$PI" "${FG[dim]}" "Hasło trafia bezpośrednio do sudo – TUI go nie widzi ani nie zapisuje."
    draw_help "enter" "zatwierdź" "ctrl+c" "anuluj"
    frame_end
    brow 3
    printf '\e[%d;%dH\e[?25h' "$REPLY" "$PI"
    [[ -n "$STTY_SAVED" ]] && stty "$STTY_SAVED" <&"$TTY_FD" 2>/dev/null
    local ok=0 errf msg=""
    errf="$(mktemp)"
    # The password prompt goes to /dev/tty; stderr (error messages) is kept for the flash.
    sudo -v -p "${FG[yellow]}[sudo]$RST hasło dla %u: " <&"$TTY_FD" 2>"$errf" && sudo -n true 2>>"$errf" && ok=1
    msg="$(grep -v '^[[:space:]]*$' "$errf" | tail -n1)"; rm -f -- "$errf"
    stty -echo -icanon <&"$TTY_FD" 2>/dev/null
    printf '\e[?25l'
    if (( ok )); then sudo_keepalive; return 0; fi
    SUDO_ERR="$msg"
    return 1
}
sudo_keepalive() {
    [[ -n "$SUDO_KEEPALIVE" ]] && return 0
    ( while sleep 50; do sudo -n -v 2>/dev/null || exit 0; done ) </dev/null >/dev/null 2>&1 &
    SUDO_KEEPALIVE=$!
}

prepare_log() {
    mkdir -p "$(dirname -- "$LOG_FILE")"
    [[ -f "$LOG_FILE" ]] && mv -f -- "$LOG_FILE" "$LOG_FILE.1"
    : >"$LOG_FILE"
}

# run_job <kind> <title> <total-steps> <needs-sudo> -- command...
run_job() {
    JOB_KIND=$1 JOB_TITLE=$2 JOB_TOTAL=$3 JOB_NEEDS_SUDO=$4; shift 5
    if (( JOB_NEEDS_SUDO )) && ! ensure_sudo; then
        flash "Brak uprawnień sudo${SUDO_ERR:+: ${SUDO_ERR#sudo: }}" "${FG[red]}"
        return 1
    fi
    prepare_log
    ABORT=0 JOB_RC=0 JOB_START=$SECONDS
    set -m
    local sudo_cmd="sudo -n"; (( JOB_NEEDS_SUDO )) || sudo_cmd="sudo"
    ( cd "$REPO_DIR" && NO_COLOR=1 LUASHELL_NO_TUI=1 LUASHELL_SUDO="$sudo_cmd" DEBIAN_FRONTEND=noninteractive exec "$@" ) \
        </dev/null >>"$LOG_FILE" 2>&1 &
    JOB_PID=$!
    set +m
    SCREEN=progress
    progress_loop
}

start_install() {
    build_args
    expected_steps
    run_job install "Instalacja" "$REPLY" $(( COMP_ON[C_DEPS] )) -- bash "$INSTALL_SH" "${ARGS[@]}"
}

start_update() {
    local dry=""; (( DEMO )) && dry="--dry-run"
    local script
    # shellcheck disable=SC2016
    script='
        printf "==> Aktualizacja repozytorium\n"
        if [ -n "$2" ]; then
            printf "  -> [symulacja] git pull --ff-only\n"; sleep 0.6
            printf "  ✓ [symulacja] Repozytorium aktualne\n"
        else
            if git -C "$1" symbolic-ref -q HEAD >/dev/null; then
                printf "  -> git pull --ff-only (%s)\n" "$1"
                git -C "$1" pull --ff-only || { printf "  ✗ git pull nie powiódł się (lokalne zmiany?)\n"; exit 1; }
            else
                printf "  ! Repozytorium jest na tagu (odłączony HEAD) – pomijam git pull.\n"
            fi
            printf "  ✓ Repozytorium aktualne: %s\n" "$(git -C "$1" log -1 --format="%h %s")"
        fi
        exec bash "$1/install.sh" --yes --no-apt --no-fonts --no-wallpapers $2'
    run_job update "Aktualizacja" 2 0 -- bash -c "$script" luashell-update "$REPO_DIR" "$dry"
}

start_uninstall() {
    local -a a=(--yes)
    (( DEMO )) && a+=(--dry-run)
    (( UN_PURGE )) && a+=(--purge-quickshell)
    run_job uninstall "Odinstalowanie" $(( 3 + UN_PURGE )) "$UN_PURGE" -- bash "$UNINSTALL_SH" "${a[@]}"
}

# style for a log line by its prefix (matches scripts/common.sh)
log_style() {
    case "$1" in
        "==>"*) REPLY="$BOLD${FG[mauve]}" ;;
        "  ✓"*) REPLY="${FG[green]}" ;;
        "  !"*) REPLY="${FG[yellow]}" ;;
        "  ✗"*) REPLY="$BOLD${FG[red]}" ;;
        "  ->"*) REPLY="${FG[blue]}" ;;
        *) REPLY="${FG[dim]}" ;;
    esac
}

LOG_LINES=() STEP_N=0 STEP_TITLE=""
read_log() {
    local n=$1
    mapfile -t LOG_LINES < <(tail -n "$n" "$LOG_FILE" 2>/dev/null | sed -e 's/\x1b\[[0-9;?]*[A-Za-z]//g' -e 's/\r$//' -e 's/.*\r//' -e 's/\t/    /g')
    STEP_N="$(grep -c '^==> ' "$LOG_FILE" 2>/dev/null)" || STEP_N=0
    STEP_TITLE="$(grep '^==> ' "$LOG_FILE" 2>/dev/null | tail -n1)"; STEP_TITLE="${STEP_TITLE#==> }"
}

fmt_time() { printf -v REPLY '%02d:%02d' $(( $1 / 60 )) $(( $1 % 60 )); }

draw_progress() {
    local tick=$1 done_steps
    local avail=$(( UB - 3 ))
    read_log "$avail"
    done_steps=$STEP_N
    [[ "$STEP_TITLE" == "Gotowe"* ]] && done_steps=$(( STEP_N - 1 ))
    (( JOB_TOTAL < done_steps )) && JOB_TOTAL=$done_steps
    (( JOB_TOTAL < 1 )) && JOB_TOTAL=1
    draw_panel "$JOB_TITLE"
    brow 0; local y=$REPLY
    put "$y" "$PI" "$BOLD${FG[blue]}" "${SPIN[tick % 10]}"
    local cur=$(( done_steps < 1 ? 1 : done_steps ))
    local stxt="Krok $cur/$JOB_TOTAL"
    put "$y" $(( PI + 2 )) "$BOLD${FG[text]}" "$stxt"
    put "$y" $(( PI + 2 + ${#stxt} )) "${FG[faint]}" " · "
    put "$y" $(( PI + 5 + ${#stxt} )) "${FG[sub]}" "${STEP_TITLE:0:IW-18-${#stxt}}"
    fmt_time $(( SECONDS - JOB_START ))
    put "$y" $(( PI + IW - ${#REPLY} )) "${FG[dim]}" "$REPLY"
    # progress bar: finished steps + a half step for the running one
    local bw=$(( IW - 6 )) filled
    filled=$(( (done_steps * 2 - 1) * bw / (JOB_TOTAL * 2) ))
    (( filled < 0 )) && filled=0
    (( filled > bw )) && filled=$bw
    progress_bar 1 "$bw" "$filled" $(( (done_steps * 2 - 1) * 100 / (JOB_TOTAL * 2) ))
    # log
    local i=0 l
    for l in "${LOG_LINES[@]}"; do
        log_style "$l"; local st=$REPLY
        brow $(( 3 + i ))
        putw "$REPLY" "$PI" "$IW" "$st" "$l"
        i=$(( i + 1 ))
    done
    draw_help "ctrl+c" "przerwij" "log" "${LOG_FILE/#$HOME/\~}"
}

# progress_bar <body-row> <width> <filled> <percent>
progress_bar() {
    brow "$1"; local y=$REPLY c t s=""
    local pct=$4; (( pct < 0 )) && pct=0; (( pct > 100 )) && pct=100
    if [[ $CMODE == 24 || $CMODE == 256 ]]; then
        for (( c = 0; c < $3; c++ )); do
            grad $(( c * 1000 / ($2 > 1 ? $2 - 1 : 1) )); rgb_esc 38 "$GR" "$GG" "$GB"; s+="$REPLY━"
        done
        OUT+=$'\e['"$y;${PI}H$s$RST"
    else
        rep "━" "$3"; put "$y" "$PI" "${FG[blue]}" "$REPLY"
    fi
    rep "─" $(( $2 - $3 )); put "$y" $(( PI + $3 )) "${FG[line]}" "$REPLY"
    put "$y" $(( PI + $2 + 1 )) "${FG[sub]}" "$(printf '%4s' "$pct%")"
}

progress_loop() {
    local tick=0
    while :; do
        if (( ABORT == 1 )); then
            ABORT=2
            kill -TERM -- "-$JOB_PID" 2>/dev/null || kill -TERM "$JOB_PID" 2>/dev/null
            printf '  ✗ Przerwano (Ctrl+C)\n' >>"$LOG_FILE"
        fi
        if ! kill -0 "$JOB_PID" 2>/dev/null; then
            wait "$JOB_PID"; JOB_RC=$?
            (( ABORT )) && JOB_RC=130
            JOB_PID=""
            break
        fi
        if (( RESIZED )); then RESIZED=0; layout; fi
        if too_small; then draw_too_small
        else frame_begin; draw_header; draw_progress "$tick"; frame_end
        fi
        tick=$(( tick + 1 ))
        read_key 0.12 || true
    done
    SCREEN=finished
}

draw_done() {
    if (( JOB_RC == 0 )); then
        local t="✓ Gotowe"
        case $JOB_KIND in
            install) t="✓ Zainstalowano" ;; update) t="✓ Zaktualizowano" ;; uninstall) t="✓ Odinstalowano" ;;
        esac
        draw_panel "$t" "${FG[green]}" "$BOLD${FG[green]}"
        fmt_time $(( SECONDS - JOB_START )); local took=$REPLY
        local r=0 y
        if [[ $JOB_KIND == uninstall ]]; then
            brow 0; put "$REPLY" "$PI" "$BOLD${FG[text]}" "luashell został usunięty (czas: $took)."
            brow 2; put "$REPLY" "$PI" "${FG[sub]}" "Przeładuj Hyprlanda:"; put "$REPLY" $(( PI + 21 )) "${FG[green]}" "hyprctl reload"
            brow 3; put "$REPLY" "$PI" "${FG[sub]}" "Pakiety systemowe i czcionki nie zostały usunięte."
        else
            brow 0; put "$REPLY" "$PI" "$BOLD${FG[text]}" "luashell jest gotowy"
            put "$REPLY" $(( PI + 21 )) "${FG[dim]}" " · czas: $took"
            local -a tags=()
            case $JOB_KIND in
                install) build_steps; tags=("${TAGS[@]}") ;;
                update) tags=("Repozytorium" "Konfiguracja") ;;
            esac
            local -a nv=()
            nv+=("Wyloguj się i wybierz sesję |Hyprland| na ekranie logowania")
            if (( COMP_ON[C_HYPR] )) || [[ $JOB_KIND == update ]]; then
                nv+=("albo w działającej sesji: |hyprctl reload && qs -c luashell -n -d|")
            else
                nv+=("dopisz do hyprland.conf: |source = ~/.config/hypr/luashell.conf|")
            fi
            nv+=("|SUPER+D| launcher · |SUPER+,| ustawienia · |SUPER+/| wszystkie skróty")
            nv+=("|SUPER+T| motywy · |SUPER+W| tapety · |SUPER+Esc| menu zasilania")
            # "✓ tag" chips, wrapped
            local i x tg
            r=1; (( UB >= 11 )) && r=2
            x=$PI
            for tg in "${tags[@]}"; do
                if (( x + ${#tg} + 2 > PI + IW )); then r=$(( r + 1 )); x=$PI; fi
                brow $r; y=$REPLY
                put "$y" "$x" "${FG[green]}" "✓"
                put "$y" $(( x + 2 )) "${FG[sub]}" "$tg"
                x=$(( x + ${#tg} + 5 ))
            done
            r=$(( r + 2 ))
            brow $r; put "$REPLY" "$PI" "$BOLD${FG[mauve]}" "Co dalej:"; r=$(( r + 1 ))
            for i in "${!nv[@]}"; do
                brow $r; y=$REPLY
                put "$y" "$PI" "${FG[blue]}" "$(( i + 1 ))."
                put_rich "$y" $(( PI + 3 )) "${nv[$i]}"
                r=$(( r + 1 ))
            done
        fi
        draw_help "enter" "zakończ" "m" "menu" "log" "${LOG_FILE/#$HOME/\~}"
    else
        local t="✗ Nie powiodło się"; (( JOB_RC == 130 )) && t="✗ Przerwano"
        draw_panel "$t" "${FG[red]}" "$BOLD${FG[red]}"
        local who="install.sh"
        [[ $JOB_KIND == uninstall ]] && who="uninstall.sh"
        [[ $JOB_KIND == update ]] && who="Aktualizacja"
        local msg="zakończył się kodem $JOB_RC. Ostatnie linie logu:"
        [[ $JOB_KIND == update ]] && msg="nie powiodła się (kod $JOB_RC). Ostatnie linie logu:"
        (( JOB_RC == 130 )) && msg="przerwany (Ctrl+C). Ostatnie linie logu:"
        brow 0
        put "$REPLY" "$PI" "$BOLD${FG[text]}" "$who"
        put "$REPLY" $(( PI + ${#who} + 1 )) "${FG[sub]}" "$msg"
        read_log $(( UB - 3 ))
        local i=0 l
        for l in "${LOG_LINES[@]}"; do
            log_style "$l"; local st=$REPLY
            brow $(( 2 + i )); putw "$REPLY" "$PI" "$IW" "$st" "$l"
            i=$(( i + 1 ))
        done
        brow $(( UB - 1 )); put "$REPLY" "$PI" "${FG[yellow]}" "Pełny log: ${LOG_FILE/#$HOME/\~}"
        draw_help "enter" "menu" "q" "wyjście"
    fi
}

key_done() {
    if (( JOB_RC == 0 )); then
        case "$KEY" in
            m|M|esc) SCREEN=menu; detect_system ;;
            *) QUIT=1 ;;
        esac
    else
        case "$KEY" in
            q|Q) QUIT=1 ;;
            *) SCREEN=menu ;;
        esac
    fi
}

# ════════════════════════════════════════════════════════════════ pętla ══

QUIT=0
draw() {
    if (( RESIZED )); then RESIZED=0; layout; fi
    if too_small; then draw_too_small; return; fi
    frame_begin
    draw_header
    case $SCREEN in
        menu) draw_menu ;;
        components) draw_components ;;
        options) draw_options ;;
        summary) draw_summary ;;
        uninstall) draw_uninstall ;;
        finished) draw_done ;;
    esac
    # messages (e.g. a failed sudo) replace the key hints until the next key
    if [[ -n "$FLASH" && $SCREEN != components ]]; then
        local blank; printf -v blank '%*s' "$COLS" ""
        put "$HELP_ROW" 1 "" "$blank"
        center_col $(( ${#FLASH} + 2 ))
        put "$HELP_ROW" "$REPLY" "$FLASH_ST" "✗ ${FLASH:0:COLS-4}"
    fi
    frame_end
}

tui_main() {
    exec {TTY_FD}<>/dev/tty
    init_colors
    build_logo
    trap cleanup EXIT
    trap on_int INT TERM
    trap 'RESIZED=1' WINCH
    tui_enter
    layout
    while (( ! QUIT )); do
        draw
        read_key 0.25 || continue
        if too_small; then [[ "$KEY" == q || "$KEY" == Q ]] && QUIT=1; continue; fi
        [[ $SCREEN == components ]] || FLASH=""
        case $SCREEN in
            menu) key_menu ;;
            components) key_components ;;
            options) key_options ;;
            summary) key_summary ;;
            uninstall) key_uninstall ;;
            finished) key_done ;;
        esac
    done
    tui_leave
    final_message
}

# printed on the normal screen after leaving the TUI, so it stays in the scrollback
final_message() {
    local b="" g="" d="" r=""
    if [[ $CMODE != 0 ]]; then b=$'\e[1m'; g=$'\e[32m'; d=$'\e[2m'; r=$'\e[0m'; fi
    [[ $SCREEN == finished ]] || { printf '%sluashell:%s do zobaczenia!\n' "$b" "$r"; return; }
    if (( JOB_RC == 0 )); then
        printf '%s%s✓ luashell: %s zakończona.%s\n' "$b" "$g" "${JOB_TITLE,,}" "$r"
        if [[ $JOB_KIND != uninstall ]]; then
            printf '  Zaloguj się do sesji Hyprland albo uruchom: %sqs -c luashell -n -d%s\n' "$b" "$r"
            printf '  SUPER+D – launcher · SUPER+, – ustawienia · SUPER+/ – skróty\n'
        fi
    else
        printf '%s✗ luashell: %s nie powiodła się (kod %d).%s\n' "$b" "${JOB_TITLE,,}" "$JOB_RC" "$r"
    fi
    printf '  %sLog: %s%s\n' "$d" "$LOG_FILE" "$r"
}

# ═══════════════════════════════════════════════════════ tryb tekstowy ══
# TERM=dumb / brak terminala: zwykłe pytania, potem install.sh z tymi samymi opcjami.

ask_yn() {
    local reply def=$2 hint="[T/n]"
    [[ $def == n ]] && hint="[t/N]"
    read -r -p "  $1 $hint " reply <&"$TTY_FD" || reply=""
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[YyTt] ]]
}

plain_main() {
    CMODE=0
    build_logo
    printf '\n'
    printf '%s\n' "${LOGO[@]}"
    printf '\nDynamic Island shell dla Hyprlanda\n'
    printf '%s · %s%s · wsparcie: %s\n' "$SYS_OS" "$DISTRO_FAMILY" "${DISTRO_PM:+/$DISTRO_PM}" "$DISTRO_SUPPORT_LABEL"
    printf 'Hyprland %s · Quickshell %s\n\n' "${SYS_HYPR:-brak}" "${SYS_QS:-brak}"
    printf '  1) Zainstaluj\n  2) Zaktualizuj\n  3) Odinstaluj\n  4) Wyjdź\n'
    local choice i
    read -r -p "Wybór [1]: " choice <&"$TTY_FD" || choice=4
    case "${choice:-1}" in
        1)
            printf '\nCo zainstalować?\n'
            for i in "${!COMP_LABEL[@]}"; do
                if (( MANUAL && (i == C_DEPS || i == C_QS) )); then
                    printf '  %s – %s\n' "${COMP_LABEL[$i]}" "${COMP_DESC[$i]}"; continue
                fi
                local def=n; (( COMP_ON[i] )) && def=y
                if ask_yn "${COMP_LABEL[$i]} – ${COMP_DESC[$i]}?" "$def"; then COMP_ON[i]=1; else COMP_ON[i]=0; fi
            done
            (( COMP_ON[C_QS] )) && COMP_ON[C_DEPS]=1
            (( C_HYPRPKG >= 0 && COMP_ON[C_HYPRPKG] )) && COMP_ON[C_DEPS]=1
            if (( COMP_ON[C_QS] )) && ask_yn "Budować Quickshell zawsze ze źródeł?" n; then QS_SRC=1; fi
            if ask_yn "Płaski pasek zamiast wyspy?" n; then BAR=1; fi
            printf '\nMotywy:\n'
            for i in "${!THEME_IDS[@]}"; do printf '  %2d) %s\n' $(( i + 1 )) "${THEME_NAMES[$i]}"; done
            read -r -p "Motyw startowy [$(( THEME + 1 ))]: " choice <&"$TTY_FD" || choice=""
            if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#THEME_IDS[@]} )); then THEME=$(( choice - 1 )); fi
            build_args
            printf '\nPolecenie: ./install.sh %s\n' "${ARGS[*]}"
            ask_yn "Uruchomić instalację?" y || exit 0
            exec bash "$INSTALL_SH" "${ARGS[@]}" <&"$TTY_FD" ;;
        2)
            (( DEMO )) || git -C "$REPO_DIR" pull --ff-only || exit 1
            local -a a=(--yes --no-apt --no-fonts --no-wallpapers); (( DEMO )) && a+=(--dry-run)
            exec bash "$INSTALL_SH" "${a[@]}" ;;
        3)
            local -a a=(); (( DEMO )) && a+=(--dry-run)
            exec bash "$UNINSTALL_SH" "${a[@]}" <&"$TTY_FD" ;;
        *) exit 0 ;;
    esac
}

# ═════════════════════════════════════════════════════════════════ start ══

main() {
    if [[ $EUID -eq 0 && $DEMO == 0 ]]; then
        printf 'luashell: nie uruchamiaj instalatora jako root – sam poprosi o sudo.\n' >&2
        exit 1
    fi
    load_themes
    load_current_prefs
    detect_system
    if [[ ! -r /dev/tty || ! -w /dev/tty ]] || ! { : <>/dev/tty; } 2>/dev/null; then
        printf 'luashell: brak terminala – uruchom ./install.sh z opcjami (./install.sh --help).\n' >&2
        exit 1
    fi
    if [[ "${TERM:-dumb}" == dumb || ! -t 1 || -n "${LUASHELL_PLAIN:-}" ]]; then
        exec {TTY_FD}<>/dev/tty
        plain_main
    else
        tui_main
    fi
}

main "$@"; exit $?
