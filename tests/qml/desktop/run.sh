#!/usr/bin/env bash
# QML tests of the desktop widgets, the editor's layer / gallery / options and the welcome
# cards, run with Qt's qmltestrunner (QtQuick + QtTest ≥ 6.4, no Quickshell needed):
#     tests/qml/desktop/run.sh            (SHOTS=dir to also save screenshots there)
# The real modules/desktop, modules/settings and a few common files are copied into a
# temporary tree next to stub singletons (Theme, ShellState, Settings, SystemStats, Cava,
# Media, Weather) and stub Quickshell / QtQuick.Shapes modules.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
runner="${QMLTESTRUNNER:-$(command -v qmltestrunner || echo /usr/lib/qt6/bin/qmltestrunner)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

c="$tmp/config"
mkdir -p "$c/common" "$c/services" "$c/modules"
cp -r "$repo/config/modules/desktop" "$repo/config/modules/settings" "$repo/config/modules/welcome" "$c/modules/" 2>/dev/null || true
cp "$repo"/config/common/{GlassPanel,PanelSpring,GlassShadow,Logo,Presence}.qml "$c/common/"
cp "$here"/stubs/common/* "$c/common/"
cp "$here"/stubs/services/* "$c/services/"
cp -r "$here/stubs/imports" "$tmp/imports"
cp -r "$repo/tests/qml/stubs/imports/Quickshell/Widgets" "$tmp/imports/Quickshell/"
# WelcomeOverlay.qml without the layer-shell window: Scope / LazyLoader / PanelWindow → Item.
python3 - "$repo/config/modules/welcome/WelcomeOverlay.qml" "$c/modules/welcome/WelcomeOverlay.qml" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
s = s.replace('import Quickshell\nimport Quickshell.Wayland\n', '')
s = s.replace('Scope {\n    id: root\n', 'Item {\n    id: root\n    anchors.fill: parent\n', 1)
s = s.replace('LazyLoader {\n        active: presence.active\n', 'Item {\n        anchors.fill: parent\n        visible: presence.active\n', 1)
s = s.replace('PanelWindow {\n            id: win\n', 'Item {\n            id: win\n            anchors.fill: parent\n', 1)
s = re.sub(r'\n\s*(screen: ShellState.overlayScreen|color: "transparent"|anchors \{ top: true; bottom: true; left: true; right: true \}|exclusionMode: [^\n]*|WlrLayershell\.[^\n]*|mask: [^\n]*|Region \{ id: passThrough \})', '', s)
open(sys.argv[2], 'w').write(s)
PY
shots="${SHOTS:-}"
for f in "$here"/tst_*.qml; do
    d="$c/modules/desktop"; [[ "$(basename "$f")" == tst_welcome* ]] && d="$c/modules/welcome"
    sed "s#@SHOTS@#$shots#g" "$f" > "$d/$(basename "$f")"
done

status=0
for t in "$c"/modules/desktop/tst_*.qml "$c"/modules/welcome/tst_*.qml; do
    if ! out="$(QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" "$runner" -import "$tmp/imports" -input "$t" 2>&1)"; then
        status=1
    fi
    grep -v 'XDG_RUNTIME_DIR' <<<"$out" || true
done
exit $status
