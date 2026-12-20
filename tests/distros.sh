#!/usr/bin/env bash
# shellcheck source-path=SCRIPTDIR/..
# expect/pass/fail always return 0, so "A && B || C" is safe here:
# shellcheck disable=SC2015
# Distribution tests for install.sh (no root, no network, nothing outside a temp dir):
#   1. detection (scripts/distros.sh) for every file in tests/os-release/,
#   2. `install.sh --dry-run --yes` per family – planned commands,
#   3. the real code path with stub package managers (apt-cache, pacman, dnf, zypper, xbps,
#      dpkg-query, rpm) and HYPRSHELL_SUDO pointing at a logger: checks the exact commands,
#   4. config install: VERSION copy, hyprshell-settings.conf created once, idempotence.
#
#   bash tests/distros.sh            (exit code 0 = all passed)
set -uo pipefail
export LC_ALL=C.UTF-8 NO_COLOR=1 HYPRSHELL_DRY_DELAY=0 HYPRSHELL_NO_TUI=1
# the test container may run as root; install.sh refuses root otherwise (nothing here uses real sudo)
export HYPRSHELL_TEST_ALLOW_ROOT=1

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
OSR="$ROOT/tests/os-release"
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT

PASS=0 FAIL=0
pass() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; [[ -z "${2:-}" ]] || printf '%s\n' "$2" | sed 's/^/       | /' | head -n 40; }

# expect <name> <haystack> <needle>…  (each needle must occur; "!x" = must NOT occur)
expect() {
    local name="$1" out="$2" n; shift 2
    for n in "$@"; do
        if [[ "$n" == '!'* ]]; then
            if grep -qF -- "${n#!}" <<<"$out"; then fail "$name: nieoczekiwane '${n#!}'" "$out"; return; fi
        elif ! grep -qF -- "$n" <<<"$out"; then
            fail "$name: brak '$n'" "$out"; return
        fi
    done
    pass "$name"
}

# ── stubs ─────────────────────────────────────────────────────────────────────────────
STUB="$TMP/bin"
mkdir -p "$STUB"
cat >"$STUB/fakepm" <<'EOF'
#!/usr/bin/env bash
# One stub for every package manager tool. Env: FAKE_MISSING (space separated, not in repo),
# FAKE_QS_VER (quickshell version in repo, empty = missing), FAKE_PM (which tools exist).
me="${0##*/}"
missing=" ${FAKE_MISSING:-} "
ver_of() {
    case "$1" in
        quickshell) [[ -n "${FAKE_QS_VER:-}" ]] || return 1; echo "$FAKE_QS_VER" ;;
        qt6-base-dev|qt6-base|qt6-qtbase-devel|qt6-base-devel) echo 6.10.1 ;;
        wayland-protocols|wayland-protocols-devel) echo 1.45 ;;
        *) [[ "$missing" == *" $1 "* ]] && return 1; echo 1.0 ;;
    esac
}
last() { local a; for a; do :; done; printf '%s' "$a"; }
case "$me" in
    apt-cache)
        if [[ $# -eq 1 ]]; then echo " 100 http://deb.debian.org/debian trixie-backports/main amd64 Packages"; exit 0; fi
        p="$(last "$@")"
        if v="$(ver_of "$p")"; then printf '%s:\n  Installed: (none)\n  Candidate: %s-1\n' "$p" "$v"
        else printf '%s:\n  Installed: (none)\n  Candidate: (none)\n' "$p"; fi ;;
    dpkg-query|rpm) exit 1 ;;
    pacman)
        case "$1" in
            -Si) v="$(ver_of "$2")" || exit 1; printf 'Repository      : extra\nName            : %s\nVersion         : %s-1\n' "$2" "$v" ;;
            *) exit 1 ;;
        esac ;;
    dnf)
        case "$1" in
            repoquery) ver_of "$(last "$@")" || exit 0 ;;
            copr) [[ "${2:-}" == list ]] && exit 0; exit 0 ;;
            *) exit 0 ;;
        esac ;;
    zypper)
        if [[ " $* " == *" info "* ]]; then
            p="$(last "$@")"; v="$(ver_of "$p")" || { echo "package '$p' not found."; exit 0; }
            printf 'Name           : %s\nVersion        : %s-1.1\n' "$p" "$v"
        fi ;;
    xbps-query)
        if [[ "$1" == -R ]]; then p="$(last "$@")"; v="$(ver_of "$p")" || exit 2; echo "$p-${v}_1"; else exit 2; fi ;;
    xbps-install|apt-get) exit 0 ;;
esac
EOF
chmod +x "$STUB/fakepm"
cat >"$STUB/fakesudo" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$FAKE_LOG"
EOF
chmod +x "$STUB/fakesudo"

# make_path <tool…>: a PATH with only these stub tools in front of the system PATH
make_path() {
    local d="$TMP/path-${1:-none}" t
    rm -rf "$d"; mkdir -p "$d"
    for t in "$@"; do ln -s "$STUB/fakepm" "$d/$t"; done
    printf '%s' "$d"
}
# clean PATH without any package manager / qs / Hyprland from the host
BASE_PATH=""
for d in /usr/local/bin /usr/bin /bin; do
    BASE_PATH+="$d:"
done
BASE_PATH="${BASE_PATH%:}"
host_has() { command -v "$1" >/dev/null 2>&1; }
for t in qs Hyprland hyprland; do
    if host_has "$t"; then printf 'UWAGA: na tym hoście jest %s – część testów może dać inne wyniki.\n' "$t"; fi
done

# ── 1. detection ──────────────────────────────────────────────────────────────────────
printf '\n== 1. Wykrywanie dystrybucji (scripts/distros.sh)\n'
detect() {
    # shellcheck source=scripts/distros.sh
    ( source "$ROOT/scripts/distros.sh"; distro_detect "$OSR/$1"
      printf '%s|%s|%s|%s|%s|%s' "$DISTRO_FAMILY" "$DISTRO_PM" "$DISTRO_SUPPORT" "$DISTRO_QS_EXPECT" "$DISTRO_HYPR_SRC" "$DISTRO_BASE$DISTRO_BASE_VER" )
}
check_detect() {
    local got; got="$(detect "$1")"
    if [[ "$got" == "$2" ]]; then pass "detect $1 → $got"; else fail "detect $1: '$got' != '$2'"; fi
}
check_detect ubuntu-26.04        "debian|apt|full|source|official|ubuntu26.04"
check_detect ubuntu-26.10        "debian|apt|full|pkg|official|ubuntu26.10"
check_detect ubuntu-24.04        "debian|apt|none|source|official|ubuntu24.04"
check_detect debian-13           "debian|apt|experimental|pkg|backports|debian13"
check_detect debian-testing      "debian|apt|experimental|pkg|official|debian14"
check_detect debian-12           "debian|apt|none|source|official|debian12"
check_detect linuxmint-22        "debian|apt|none|source|official|ubuntu24.04"
check_detect linuxmint-23        "debian|apt|experimental|source|official|ubuntu26.04"
check_detect pop-26.04           "debian|apt|experimental|source|official|ubuntu26.04"
check_detect arch                "arch|pacman|experimental|pkg|official|"
check_detect endeavouros         "arch|pacman|experimental|pkg|official|"
check_detect cachyos             "arch|pacman|experimental|pkg|official|"
check_detect manjaro             "arch|pacman|experimental|pkg|official|"
check_detect fedora-44           "fedora|dnf|experimental|copr|copr|"
check_detect opensuse-tumbleweed "suse|zypper|experimental|auto|official|"
check_detect opensuse-leap-16    "suse|zypper|none|auto|none|"
check_detect void                "void|xbps|experimental|auto|thirdparty|"
check_detect gentoo              "gentoo|emerge|none|manual|manual|"
check_detect nixos               "nixos|nix|none|manual|manual|"
check_detect alpine              "unknown||none|source|none|"

# ── 2. dry run ────────────────────────────────────────────────────────────────────────
printf '\n== 2. install.sh --dry-run --yes (planowane polecenia)\n'
dry() {   # dry <os-release> [args…]  → output, exit code in DRY_RC
    local f="$1"; shift
    DRY_OUT="$(HOME="$TMP/home-dry" PATH="$BASE_PATH" HYPRSHELL_OS_RELEASE="$OSR/$f" \
        bash "$ROOT/install.sh" --dry-run --yes "$@" 2>&1)"
    DRY_RC=$?
}
dry ubuntu-26.04
expect "dry ubuntu-26.04: apt, build ze źródeł" "$DRY_OUT" \
    "sudo apt-get update -qq" "sudo apt-get install -y qml6-module-qtquick" "qt6-base-private-dev" \
    "Budowanie Quickshell (v0.3.2)" "Obsługiwana wersja Ubuntu (26.04)" "wsparcie: Pełne" "hyprland"
dry ubuntu-26.10
expect "dry ubuntu-26.10: quickshell z apt" "$DRY_OUT" "pakiet quickshell z repozytorium (apt)" "!Budowanie Quickshell"
dry ubuntu-24.04
[[ $DRY_RC -ne 0 ]] && expect "dry ubuntu-24.04: odmowa" "$DRY_OUT" "instalator odmówi bez --force" || fail "dry ubuntu-24.04: rc=$DRY_RC" "$DRY_OUT"
dry debian-13
expect "dry debian-13: trixie-backports" "$DRY_OUT" "sudo apt-get install -y -t trixie-backports quickshell hyprland"
dry debian-testing
expect "dry debian-testing: quickshell+hyprland z apt" "$DRY_OUT" "pakiet quickshell z repozytorium (apt)" "quickshell hyprland" "!trixie-backports"
dry linuxmint-23
expect "dry linuxmint-23: jak Ubuntu 26.04" "$DRY_OUT" "baza: ubuntu 26.04" "Eksperymentalne" "Budowanie Quickshell"
dry linuxmint-22
[[ $DRY_RC -ne 0 ]] && pass "dry linuxmint-22 (baza 24.04): odmowa" || fail "dry linuxmint-22: rc=$DRY_RC" "$DRY_OUT"
dry linuxmint-22 --force
expect "dry linuxmint-22 --force: próba" "$DRY_OUT" "--force: nieobsługiwane" "sudo apt-get install -y"
dry arch
expect "dry arch: pacman -Syu --needed --noconfirm" "$DRY_OUT" \
    "sudo pacman -Syu --needed --noconfirm qt6-base qt6-declarative" "qt6-5compat" "quickshell hyprland" "!Budowanie Quickshell" "!apt-get"
dry arch --from-source
expect "dry arch --from-source: build + cli11" "$DRY_OUT" "Budowanie Quickshell" "cli11" "!quickshell hyprland"
dry endeavouros --aur-helper paru
expect "dry endeavouros --aur-helper paru" "$DRY_OUT" "paru -S --needed --noconfirm quickshell"
dry arch --without-hyprland
expect "dry arch --without-hyprland" "$DRY_OUT" "--without-hyprland" "!dodaję pakiet hyprland"
dry fedora-44
expect "dry fedora-44: COPR quickshell" "$DRY_OUT" \
    "sudo dnf copr enable -y errornointernet/quickshell" "sudo dnf install -y qt6-qtbase" "--with-hyprland" "!copr enable -y lionheartp"
dry fedora-44 --with-hyprland
expect "dry fedora-44 --with-hyprland: COPR Hyprland" "$DRY_OUT" "sudo dnf copr enable -y lionheartp/Hyprland" "quickshell hyprland"
dry fedora-44 --no-copr
expect "dry fedora-44 --no-copr: build" "$DRY_OUT" "--no-copr" "Budowanie Quickshell" "qt6-qtbase-private-devel" "!copr enable"
dry opensuse-tumbleweed
expect "dry opensuse-tumbleweed: zypper" "$DRY_OUT" "sudo zypper --non-interactive refresh" \
    "sudo zypper --non-interactive install qt6-declarative-imports" "hyprland" "qt6-base-private-devel"
dry opensuse-leap-16
[[ $DRY_RC -ne 0 ]] && pass "dry opensuse-leap-16: odmowa" || fail "dry opensuse-leap-16: rc=$DRY_RC" "$DRY_OUT"
dry void
expect "dry void: xbps, bez hyprland" "$DRY_OUT" "sudo xbps-install -Sy qt6-base" "blackhole-vl" "!dodaję pakiet hyprland" "Budowanie Quickshell"
dry gentoo
expect "dry gentoo: instrukcja" "$DRY_OUT" "eselect repository enable guru" "gui-apps/quickshell" "![symulacja] sudo"
dry nixos
expect "dry nixos: instrukcja" "$DRY_OUT" "programs.hyprland.enable = true;" "quickshell" "![symulacja] sudo"
dry alpine
[[ $DRY_RC -ne 0 ]] && expect "dry alpine: odmowa bez --force" "$DRY_OUT" "--force" || fail "dry alpine: rc=$DRY_RC" "$DRY_OUT"
dry alpine --force
expect "dry alpine --force: build bez pakietów" "$DRY_OUT" "Qt >= 6.6" "Pomijam instalację pakietów" "Budowanie Quickshell"
dry arch --no-deps
expect "dry --no-deps: bez pakietów" "$DRY_OUT" "Pomijam menedżer pakietów" "!pacman" "VERSION (" "hyprshell-settings.conf"

# ── 3. real path with stub package managers ───────────────────────────────────────────
printf '\n== 3. Prawdziwa ścieżka z atrapami menedżerów pakietów (HYPRSHELL_SUDO = logger)\n'
real() {   # real <os-release> <tools> [args…]   (FAKE_* from the environment)
    local f="$1" tools="$2"; shift 2
    local p; local -a tl=()
    read -r -a tl <<<"$tools"
    p="$(make_path "${tl[@]+"${tl[@]}"}")"
    : >"$TMP/sudo.log"
    REAL_OUT="$(HOME="$TMP/home-real" PATH="$p:$BASE_PATH" HYPRSHELL_OS_RELEASE="$OSR/$f" \
        HYPRSHELL_SUDO="$STUB/fakesudo" FAKE_LOG="$TMP/sudo.log" \
        bash "$ROOT/install.sh" --yes --no-fonts --no-config --no-wallpapers "$@" 2>&1)"
    REAL_RC=$?
    REAL_LOG="$(cat "$TMP/sudo.log")"
}
FAKE_QS_VER=0.3.2 real arch "pacman"
expect "real arch: pacman -Syu --needed --noconfirm … quickshell hyprland" "$REAL_LOG" \
    "pacman -Syu --needed --noconfirm qt6-base" " hyprland" " quickshell"
FAKE_QS_VER=0.3.2 FAKE_MISSING="papirus-icon-theme noto-fonts-emoji" real manjaro "pacman"
expect "real manjaro: brakujące opcjonalne pominięte" "$REAL_OUT$REAL_LOG" \
    "Pomijam niedostępny pakiet opcjonalny: papirus-icon-theme" "!papirus-icon-theme qt"
FAKE_QS_VER=0.3.2 FAKE_MISSING="qt6-5compat" real arch "pacman"
[[ $REAL_RC -ne 0 ]] && expect "real arch: brak wymaganego pakietu → błąd" "$REAL_OUT" "Brak wymaganych pakietów w repozytoriach: qt6-5compat" \
    || fail "real arch brak wymaganego: rc=$REAL_RC" "$REAL_OUT"
FAKE_QS_VER=0.2.1 real fedora-44 "dnf rpm"
expect "real fedora-44: COPR + dnf install -y" "$REAL_LOG" \
    "dnf makecache -q" "dnf copr enable -y errornointernet/quickshell" "dnf install -y qt6-qtbase" "quickshell"
FAKE_QS_VER=0.2.1 real fedora-44 "dnf rpm" --with-hyprland
expect "real fedora-44 --with-hyprland: oba COPR" "$REAL_LOG" "dnf copr enable -y lionheartp/Hyprland" "dnf copr enable -y errornointernet/quickshell" "hyprland"
FAKE_QS_VER=0.3.0 real debian-13 "apt-get apt-cache dpkg-query"
expect "real debian-13: -t trixie-backports" "$REAL_LOG" "apt-get update -qq" "apt-get install -y qml6-module-qtquick" \
    "apt-get install -y -t trixie-backports hyprland quickshell"
FAKE_QS_VER=0.3.0 real ubuntu-26.10 "apt-get apt-cache dpkg-query"
expect "real ubuntu-26.10: quickshell z apt (zachowanie bez zmian)" "$REAL_OUT$REAL_LOG" \
    "Ubuntu ma pakiet quickshell (0.3.0-1) – instaluję z apt" "apt-get install -y qml6-module-qtquick" "quickshell" "!-t "
FAKE_QS_VER=0.3.2 real opensuse-tumbleweed "zypper rpm"
expect "real opensuse-tumbleweed: zypper --non-interactive" "$REAL_LOG" "zypper --non-interactive refresh" \
    "zypper --non-interactive install qt6-declarative-imports" " hyprland" " quickshell"
FAKE_QS_VER=0.3.2 real void "xbps-install xbps-query"
expect "real void: xbps-install -Sy, bez hyprland" "$REAL_OUT$REAL_LOG" "xbps-install -Sy qt6-base" "quickshell" "!quickshell hyprland" "blackhole-vl"
real nixos ""
[[ $REAL_RC -eq 0 ]] && expect "real nixos: instrukcja, kod 0, brak sudo" "$REAL_OUT$REAL_LOG" "configuration.nix" "!apt-get" \
    || fail "real nixos: rc=$REAL_RC" "$REAL_OUT"
real alpine ""
[[ $REAL_RC -ne 0 ]] && expect "real alpine: odmowa bez --force" "$REAL_OUT" "Nieznana dystrybucja" || fail "real alpine: rc=$REAL_RC" "$REAL_OUT"

# ── 4. config install ─────────────────────────────────────────────────────────────────
printf '\n== 4. Kopiowanie konfiguracji (VERSION, hyprshell-settings.conf, idempotencja)\n'
H="$TMP/home-cfg"
cfg() { HOME="$H" PATH="$BASE_PATH" HYPRSHELL_OS_RELEASE="$OSR/arch" bash "$ROOT/install.sh" --yes --no-deps --no-wallpapers 2>&1; }
out="$(cfg)"
if cmp -s "$ROOT/VERSION" "$H/.config/quickshell/hyprshell/VERSION"; then pass "VERSION skopiowany"; else fail "VERSION nie skopiowany" "$out"; fi
if [[ -f "$H/.config/hypr/hyprshell-settings.conf" && ! -s "$H/.config/hypr/hyprshell-settings.conf" ]]; then
    pass "pusty hyprshell-settings.conf utworzony"
else fail "brak pustego hyprshell-settings.conf" "$out"; fi
echo 'general:gaps_in = 3' >"$H/.config/hypr/hyprshell-settings.conf"
out="$(cfg)"
if grep -q gaps_in "$H/.config/hypr/hyprshell-settings.conf"; then pass "hyprshell-settings.conf nie jest nadpisywany"; else fail "hyprshell-settings.conf nadpisany" "$out"; fi
if compgen -G "$H/.config/quickshell/hyprshell.bak-*" >/dev/null; then fail "druga instalacja zrobiła kopię .bak (VERSION psuje porównanie)" "$out"
else expect "druga instalacja: konfiguracja bez zmian" "$out" "Konfiguracja Quickshell bez zmian"; fi

printf '\n%d ok, %d błędów\n' "$PASS" "$FAIL"
[[ $FAIL -eq 0 ]]
