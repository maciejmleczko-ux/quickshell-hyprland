import QtQuick
import Quickshell.Hyprland
import "../../common"
import "../../services"

// Workspace indicators. Settings.workspaceCount persistent slots (1…N) plus any other
// workspace that currently lives on this monitor. Three states:
//   empty    – small dim dot
//   occupied – brighter dot (the workspace has windows)
//   active   – wider accent pill (sliding indicator, spring on x / width)
// Urgent workspaces turn the bad colour. On multi-monitor setups a persistent slot whose
// workspace lives on another monitor is left out of this monitor's row.
// Click = go to the workspace (also empty ones), scroll = cycle.
Item {
    id: root

    required property HyprlandMonitor monitor
    // Narrow screens: slightly smaller dots.
    property bool dots: false

    // Regular + named workspaces (named ones have negative ids in Hyprland); no special ones.
    readonly property var all: Hyprland.workspaces.values.filter(ws => !ws.name.startsWith("special:"))
    readonly property var byId: {
        const m = {};
        for (const ws of root.all) m[ws.id] = ws;
        return m;
    }
    readonly property var slotIds: {
        const ids = [];
        const n = Math.max(0, Settings.workspaceCount ?? 0);
        for (let i = 1; i <= n; i++) {
            const ws = root.byId[i];
            if (!ws || ws.monitor === root.monitor) ids.push(i);
        }
        for (const ws of root.all) {
            if (ws.monitor === root.monitor && !ids.includes(ws.id)) ids.push(ws.id);
        }
        return ids.sort((a, b) => a - b);
    }
    readonly property int activeIndex: root.slotIds.findIndex(id => {
        const ws = root.byId[id];
        return ws && ws.active && ws.monitor === root.monitor;
    })
    readonly property var activeWorkspace: root.activeIndex >= 0 ? root.byId[root.slotIds[root.activeIndex]] : null
    readonly property Item activeItem: root.activeIndex >= 0 && root.activeIndex < pills.count
        ? pills.itemAt(root.activeIndex) : null

    function focusWorkspace(id: int): void {
        const ws = root.byId[id];
        if (ws) { ws.activate(); return; }
        // Empty slot: the workspace does not exist yet – ask Hyprland to create/focus it.
        if (Hyprland.usingLua ?? false) Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })");
        else Hyprland.dispatch("workspace " + id);
    }
    function cycle(step: int): void {
        const list = root.slotIds;
        if (list.length < 2) return;
        const current = Math.max(0, root.activeIndex);
        root.focusWorkspace(list[(current + step + list.length) % list.length]);
    }

    readonly property int dotH: root.dots ? Theme.px(7) : Theme.px(9)
    readonly property real activeFactor: 2.6

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.px(18)

    // Sliding active indicator.
    Rectangle {
        id: indicator
        visible: root.activeItem !== null
        y: Math.round((root.height - height) / 2)
        height: root.dotH
        radius: height / 2
        // Focused monitor: accent; active workspace of an unfocused monitor: fg dimmed.
        color: root.activeWorkspace?.urgent ? Theme.bad
             : root.activeWorkspace?.focused ? Theme.accent : Theme.fgDim
        x: root.activeItem ? row.x + root.activeItem.x : 0
        width: root.activeItem ? root.activeItem.width : 0
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
        Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.dots ? Theme.px(5) : Theme.px(6)

        Repeater {
            id: pills
            // An int model: delegates are only recreated when the number of slots changes,
            // so the widen/narrow springs keep running across workspace switches.
            model: root.slotIds.length

            Rectangle {
                id: pill
                required property int index
                readonly property int wsId: root.slotIds[pill.index] ?? 0
                readonly property var ws: root.byId[pill.wsId] ?? null
                readonly property bool active: pill.index === root.activeIndex
                readonly property bool occupied: (pill.ws?.toplevels?.values?.length ?? 0) > 0
                readonly property bool urgent: pill.ws?.urgent ?? false

                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: root.dotH
                implicitWidth: pill.active ? Math.round(root.dotH * root.activeFactor) : root.dotH
                radius: height / 2
                // The active one is drawn by the sliding indicator.
                color: pill.active ? "transparent"
                     : pill.urgent ? Theme.bad
                     : wsMouse.containsMouse ? Theme.fg
                     : pill.occupied ? Theme.fgDim
                     : Theme.surfaceHi
                scale: wsMouse.pressed ? Theme.pressScale * 0.9 : 1

                Behavior on implicitWidth { enabled: !Theme.reduceMotion; PanelSpring {} }
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    // Dots are tiny: a bigger click target.
                    anchors.margins: -Theme.px(4)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.focusWorkspace(pill.wsId)
                }
            }
        }
    }

    // Scroll anywhere over the strip to switch.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.cycle(event.angleDelta.y > 0 ? -1 : 1)
    }
}
