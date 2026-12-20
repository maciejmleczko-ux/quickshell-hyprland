import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Desktop widgets of one monitor: analog clock and GitHub contributions card.
// A transparent full-screen layer on WlrLayer.Bottom (above the wallpaper, below windows)
// whose input mask covers only the widgets, so the desktop stays clickable around them.
//
// Positions and switches come from Settings.clockWidget / Settings.githubWidget
// ({ enabled, x, y }, x/y = top-left corner as a fraction of the screen). Drag a widget
// to move it; the new position is written back to settings.json on release.
// Sizes follow the monitor (shorter side / 1080, clamped), so portrait and small screens fit.
PanelWindow {
    id: win

    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "hyprshell-widgets"
    WlrLayershell.layer: WlrLayer.Bottom
    // Keyboard only while the GitHub name field is shown (click it to type).
    WlrLayershell.keyboardFocus: ghLoader.item && ghLoader.item.wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property bool clockOn: Settings.clockWidget?.enabled ?? true
    readonly property bool githubOn: Settings.githubWidget?.enabled ?? false
    visible: win.clockOn || win.githubOn

    readonly property real sc: Math.max(0.7, Math.min(1.6, Math.min(win.width, win.height) / 1080))

    mask: Region {
        Region { item: clockLoader.item }
        Region { item: ghLoader.item }
    }

    function clampX(frac: real, w: real): real {
        return Math.round(Math.max(0, Math.min(win.width - w, (isNaN(frac) ? 0.5 : frac) * win.width)));
    }
    function clampY(frac: real, h: real): real {
        return Math.round(Math.max(0, Math.min(win.height - h, (isNaN(frac) ? 0.5 : frac) * win.height)));
    }
    // Writes a new object (JsonAdapter only saves on assignment, not on in-place edits).
    function savePos(key: string, item: Item): void {
        if (win.width <= 0 || win.height <= 0) return;
        const cur = Settings[key] || {};
        Settings[key] = Object.assign({}, cur, {
            x: Math.round(item.x / win.width * 10000) / 10000,
            y: Math.round(item.y / win.height * 10000) / 10000
        });
    }

    // ── Clock ──
    Loader {
        id: clockLoader
        active: win.clockOn
        sourceComponent: AnalogClock {
            id: clock
            size: Math.round(Theme.px(240) * win.sc)
            x: win.clampX(Settings.clockWidget?.x ?? 0.72, width)
            y: win.clampY(Settings.clockWidget?.y ?? 0.22, height)

            DragHandler {
                id: clockDrag
                target: clock
                xAxis.minimum: 0
                xAxis.maximum: win.width - clock.width
                yAxis.minimum: 0
                yAxis.maximum: win.height - clock.height
                cursorShape: Qt.ClosedHandCursor
                onActiveChanged: if (!active) {
                    win.savePos("clockWidget", clock);
                    clock.x = Qt.binding(() => win.clampX(Settings.clockWidget?.x ?? 0.72, clock.width));
                    clock.y = Qt.binding(() => win.clampY(Settings.clockWidget?.y ?? 0.22, clock.height));
                }
            }
            HoverHandler { cursorShape: clockDrag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor }
        }
    }

    // ── GitHub ──
    Loader {
        id: ghLoader
        active: win.githubOn
        sourceComponent: GitHubCard {
            id: gh
            scaleFactor: win.sc
            maxWidth: win.width * 0.94
            width: implicitWidth
            height: implicitHeight
            x: win.clampX(Settings.githubWidget?.x ?? 0.06, width)
            y: win.clampY(Settings.githubWidget?.y ?? 0.56, height)

            DragHandler {
                id: ghDrag
                target: gh
                xAxis.minimum: 0
                xAxis.maximum: win.width - gh.width
                yAxis.minimum: 0
                yAxis.maximum: win.height - gh.height
                cursorShape: Qt.ClosedHandCursor
                onActiveChanged: if (!active) {
                    win.savePos("githubWidget", gh);
                    gh.x = Qt.binding(() => win.clampX(Settings.githubWidget?.x ?? 0.06, gh.width));
                    gh.y = Qt.binding(() => win.clampY(Settings.githubWidget?.y ?? 0.56, gh.height));
                }
            }
        }
    }
}
