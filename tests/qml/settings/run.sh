#!/usr/bin/env bash
# QML tests of the settings panel's "Okna" and "Terminal" sections together with the real
# services/HyprSettings.qml, services/Terminal.qml and their .js modules, run with Qt's
# qmltestrunner (QtQuick + QtTest ≥ 6.4, no Quickshell needed):
#     tests/qml/settings/run.sh            (SHOTS=dir to also save screenshots there)
# Stub Quickshell / Quickshell.Io / Quickshell.Hyprland modules record every command the
# services would run (Quickshell.calls) and answer `hyprctl version` / the terminal detection.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
runner="${QMLTESTRUNNER:-$(command -v qmltestrunner || echo /usr/lib/qt6/bin/qmltestrunner)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

c="$tmp/config"
mkdir -p "$c/common" "$c/services" "$c/modules"
cp -r "$repo/config/modules/settings" "$c/modules/"
cp "$repo"/config/common/{AppIcon,PanelSpring}.qml "$c/common/"
cp "$here"/stubs/common/* "$c/common/"
cp "$here"/stubs/services/* "$c/services/"
cp "$repo"/config/services/{HyprSettings.qml,Terminal.qml,windows.js,terminal.js} "$c/services/"
cp -r "$here/stubs/imports" "$tmp/imports"
shots="${SHOTS:-}"
for f in "$here"/tst_*.qml; do sed "s#@SHOTS@#$shots#g" "$f" > "$c/modules/settings/$(basename "$f")"; done

status=0
for t in "$c"/modules/settings/tst_*.qml; do
    if ! out="$(QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" "$runner" -import "$tmp/imports" -input "$t" 2>&1)"; then
        status=1
    fi
    grep -v 'XDG_RUNTIME_DIR' <<<"$out" || true
done
exit $status
