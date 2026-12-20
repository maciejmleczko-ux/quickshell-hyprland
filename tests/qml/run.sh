#!/usr/bin/env bash
# QML behaviour tests of the wallpaper carousel and the desktop background transitions,
# run with Qt's qmltestrunner (QtQuick + QtTest ≥ 6.4, no Quickshell needed):
#     tests/qml/run.sh
# The real modules/wallpaper files are copied into a temporary tree next to stub singletons
# (Theme, Wallpaper, Settings) and a stub Quickshell.Widgets; Background.qml is turned from
# a PanelWindow into an Item. Set QMLTESTRUNNER to override the binary.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
runner="${QMLTESTRUNNER:-$(command -v qmltestrunner || echo /usr/lib/qt6/bin/qmltestrunner)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

w="$tmp/config/modules/wallpaper"
mkdir -p "$w" "$tmp/config/common" "$tmp/config/services" "$tmp/img"
cp "$repo"/config/modules/wallpaper/{WallpaperCarousel.qml,CarouselCard.qml,Reveal.qml,carousel.js} "$w/"
cp "$here/stubs/CardShadow.qml" "$w/"
cp "$here"/stubs/common/* "$tmp/config/common/"
cp -r "$here/stubs/imports" "$tmp/imports"
for f in "$here"/stubs/services/*; do sed "s#@IMG@#$tmp/img#g" "$f" > "$tmp/config/services/$(basename "$f")"; done
for f in "$here"/tst_*.qml; do sed "s#@IMG@#$tmp/img#g" "$f" > "$w/$(basename "$f")"; done

# Background.qml without the layer-shell window around it.
python3 - "$repo/config/modules/wallpaper/Background.qml" "$w/Background.qml" <<'PY'
import re, sys
s = open(sys.argv[1]).read()
s = s.replace('import Quickshell\nimport Quickshell.Wayland\n', '')
s = s.replace('PanelWindow {', 'Item {\n    property var screen: ({ name: "T" })\n    property real devicePixelRatio: 1', 1)
s = re.sub(r'\n    color: Theme.bgAlt\n    anchors \{[^}]*\}\n    exclusionMode: ExclusionMode.Ignore\n', '\n', s)
s = re.sub(r'\n    WlrLayershell\.[^\n]*', '', s)
open(sys.argv[2], 'w').write(s)
PY

# Four flat-colour test images (binary PPM, read natively by Qt).
python3 - "$tmp/img" <<'PY'
import sys
for i, c in enumerate([(200, 40, 40), (40, 200, 40), (40, 40, 200), (200, 200, 40)]):
    with open(f"{sys.argv[1]}/{i}.ppm", "wb") as f:
        f.write(b"P6 64 36 255\n" + bytes(c) * (64 * 36))
PY

status=0
for t in "$w"/tst_*.qml; do
    if ! out="$(QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" "$runner" -import "$tmp/imports" -input "$t" 2>&1)"; then
        status=1
    fi
    grep -v 'XDG_RUNTIME_DIR' <<<"$out" || true
done
exit $status
