#!/usr/bin/env bash
# Small file helper for the settings panel (services/HyprSettings.qml, services/Terminal.qml).
# Everything the shell adds to a user's own file sits between two marker lines, so it can be
# replaced or removed again (also by uninstall.sh) without touching anything else.
#
#   userfiles.sh write FILE CONTENT            atomic write; prints "changed" when the content changed
#   userfiles.sh block-add FILE BEGIN END CONTENT top|bottom
#                                              put CONTENT (which starts with BEGIN… and ends with END)
#                                              into FILE: replaces an existing block, otherwise backs the
#                                              file up once (FILE.bak-<name>) and prepends / appends it
#   userfiles.sh block-remove FILE BEGIN END   delete the block (BEGIN = line prefix, END = whole line)
#   userfiles.sh remove FILE…                  delete generated files
#   userfiles.sh kitty-reload                  SIGUSR1 to every kitty: reloads kitty.conf (kitty ≥ 0.24)
set -euo pipefail

cmd="${1:-}"
shift || true

has_block() { # FILE BEGIN
    [[ -f "$1" ]] && grep -qF -- "$2" "$1"
}

strip_block() { # FILE BEGIN END → stdout without the block
    awk -v b="$2" -v e="$3" '
        !skip && index($0, b) == 1 { skip = 1; next }
        skip && $0 == e { skip = 0; next }
        !skip { print }
    ' "$1"
}

atomic() { # FILE ← stdin
    local tmp
    tmp="$(mktemp "$1.XXXXXX")"
    cat >"$tmp"
    if [[ -f "$1" ]]; then chmod --reference="$1" "$tmp" 2>/dev/null || true; fi
    mv -f -- "$tmp" "$1"
}

case "$cmd" in
    write)
        file="$1" content="$2"
        mkdir -p -- "$(dirname -- "$file")"
        if [[ -f "$file" ]] && [[ "$(cat -- "$file"; printf x)" == "${content}x" ]]; then exit 0; fi
        printf '%s' "$content" | atomic "$file"
        echo changed
        ;;
    block-add)
        file="$1" begin="$2" end="$3" content="$4" where="${5:-bottom}"
        mkdir -p -- "$(dirname -- "$file")"
        if has_block "$file" "$begin"; then
            rest="$(strip_block "$file" "$begin" "$end")"
        else
            if [[ -f "$file" && ! -e "$file.bak-${begin//[^a-zA-Z0-9]/}" ]]; then
                cp -a -- "$file" "$file.bak-${begin//[^a-zA-Z0-9]/}"
            fi
            rest="$(cat -- "$file" 2>/dev/null || true)"
        fi
        content="${content%$'\n'}"
        if [[ "$where" == top ]]; then
            { printf '%s\n' "$content"; [[ -n "$rest" ]] && printf '%s\n' "$rest"; } | atomic "$file"
        else
            { [[ -n "$rest" ]] && printf '%s\n\n' "${rest%$'\n'}"; printf '%s\n' "$content"; } | atomic "$file"
        fi
        ;;
    block-remove)
        file="$1" begin="$2" end="$3"
        has_block "$file" "$begin" || exit 0
        # Drop the block and the blank lines it leaves at the end of the file.
        strip_block "$file" "$begin" "$end" | sed -e ':a' -e '/^\n*$/{$d;N;ba' -e '}' | atomic "$file"
        ;;
    remove)
        rm -f -- "$@"
        ;;
    kitty-reload)
        pkill -USR1 -x kitty 2>/dev/null || true
        ;;
    *)
        echo "usage: userfiles.sh write|block-add|block-remove|remove|kitty-reload …" >&2
        exit 2
        ;;
esac
