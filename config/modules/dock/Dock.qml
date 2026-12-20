import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../../common"
import "../../services"

// Dock: pinned apps (Settings.dockPinned, desktop entry ids) + running apps that are not
// pinned, centred at the bottom of each monitor (above the bar when the bar is at the
// bottom). One per screen (shell.qml passes `screen`). Off by default (Settings.dockEnabled;
// the bar shows the open apps instead, island/BarApps.qml) – turn it on in the settings panel
// (Pulpit), with SUPER + SHIFT + D or `"dockEnabled": true` in settings.json.
//
//   left click    focus the app's window (again: next window of the app) or launch it
//   middle click  new instance            right click   menu (pin/unpin, actions, close)
//
// Windows come from the wlr-foreign-toplevel protocol (ToplevelManager): app id, focus,
// activate() and close() work the same with hyprland.conf and hyprland.lua, no dispatchers.
//
// Autohide (Settings.dockAutoHide, default on): the dock slides away and comes back when the
// pointer touches the bottom edge (a thin hot zone; just above the bar when the bar is at
// the bottom), while it is hovered or its menu is open, and whenever the monitor's active
// workspace has no windows. Hidden on fullscreen workspaces and when Settings.dockEnabled
// is false. Not autohiding: the dock reserves its space (exclusive zone).
PanelWindow {
    id: win

    color: "transparent"
    visible: Settings.dockEnabled
    anchors { bottom: true; left: true; right: true }

    WlrLayershell.namespace: "hyprshell-dock"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property bool autoHide: Settings.dockAutoHide
    readonly property bool barBottom: Settings.barPosition === "bottom"
    readonly property int barExtent: ShellState.barHidden ? 0 : Theme.islandBottom

    // Autohide ignores other exclusive zones, so it steps over the bar itself; otherwise the
    // compositor stacks it above the bar and it reserves its own height.
    // Set imperatively: assigning exclusiveZone switches the mode to Normal (Quickshell),
    // so a declarative binding to both would fight.
    function applyExclusion(): void {
        if (win.autoHide) win.exclusionMode = ExclusionMode.Ignore;
        else {
            win.exclusiveZone = win.hidden ? 0 : win.dockH + win.edgeGap;
            win.exclusionMode = ExclusionMode.Normal;
        }
    }
    onAutoHideChanged: win.applyExclusion()
    onHiddenChanged: win.applyExclusion()
    onDockHChanged: win.applyExclusion()
    margins.bottom: win.autoHide && win.barBottom ? win.barExtent : 0

    // ── Sizes (responsive: icons shrink to fit narrow / portrait monitors) ──
    readonly property int screenW: win.width > 0 ? win.width : (win.screen?.width ?? 1920)
    readonly property int padH: Theme.px(10)
    readonly property int padV: Theme.px(8)
    readonly property int spacing: Theme.px(8)
    readonly property int edgeGap: Theme.px(8)
    readonly property int extraButtons: 1   // the app-grid (launcher) button
    readonly property int slots: Math.max(1, win.apps.length + win.extraButtons)
    readonly property int iconSize: {
        const maxW = win.screenW - Theme.px(48) - win.padH * 2 - Theme.px(14); // separators
        const fit = Math.floor(maxW / win.slots - win.spacing);
        return Math.max(Theme.px(26), Math.min(Theme.px(44), fit));
    }
    readonly property int dockH: win.iconSize + win.padV * 2 + Theme.px(6)
    // Room above the dock for magnified icons, tooltips and the context menu.
    readonly property int headroom: Math.round(win.iconSize * 0.5) + Theme.px(40) + Theme.px(260)
    implicitHeight: win.dockH + win.edgeGap + win.headroom

    // ── Apps ────────────────────────────────────────────────
    function lower(s): string { return (s || "").toString().toLowerCase() }
    function entryClass(e): string { return e ? win.lower(e.startupClass ?? e.startupWmClass ?? "") : "" }
    function matches(app, appId: string): bool {
        if (appId === "") return false;
        if (win.lower(app.id) === appId) return true;
        const e = app.entry;
        if (!e) return false;
        return win.lower(e.id) === appId || win.entryClass(e) === appId
            || win.lower(e.id).endsWith("." + appId) || appId.endsWith("." + win.lower(e.id));
    }

    readonly property var apps: {
        void DesktopEntries.applications.values; // re-evaluate once entries are (re)loaded
        const list = [];
        for (const id of Array.from(Settings.dockPinned ?? [])) {
            const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
            if (!e) continue; // not installed
            if (list.some(a => a.entry === e)) continue;
            list.push({ id: id, entry: e, pinned: true, windows: [], name: e.name || id, icon: e.icon || id });
        }
        for (const t of Array.from(ToplevelManager.toplevels.values)) {
            const appId = win.lower(t.appId);
            if (appId === "") continue;
            let app = list.find(a => win.matches(a, appId));
            if (!app) {
                const e = DesktopEntries.heuristicLookup(t.appId);
                app = e ? list.find(a => a.entry === e) : null;
                if (!app) {
                    app = { id: e ? e.id : t.appId, entry: e, pinned: false, windows: [],
                            name: e ? (e.name || t.appId) : (t.title || t.appId), icon: e ? (e.icon || t.appId) : t.appId };
                    list.push(app);
                }
            }
            app.windows.push(t);
        }
        return list;
    }
    readonly property int firstUnpinned: win.apps.findIndex(a => !a.pinned)

    function focusApp(app): void {
        const ws = app.windows;
        if (ws.length === 0) { win.launchApp(app); return; }
        // Already focused → cycle to the app's next window.
        const i = ws.findIndex(w => w.activated);
        ws[i >= 0 ? (i + 1) % ws.length : 0].activate();
    }
    function launchApp(app): void {
        if (app.entry) app.entry.execute();
    }
    function setPinned(app, pin: bool): void {
        const cur = Array.from(Settings.dockPinned ?? []);
        if (pin) {
            if (!cur.includes(app.id)) Settings.dockPinned = cur.concat([app.id]);
        } else {
            const e = app.entry;
            Settings.dockPinned = cur.filter(id => id !== app.id && !(e && (id === e.id || DesktopEntries.byId(id) === e)));
        }
    }

    // ── Visibility ──────────────────────────────────────────
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
    readonly property var workspace: win.monitor?.activeWorkspace ?? null
    readonly property bool fullscreen: (win.workspace?.hasFullscreen ?? false)
        || (ToplevelManager.activeToplevel?.fullscreen === true
            && Array.from(ToplevelManager.activeToplevel?.screens ?? []).includes(win.screen))
    readonly property bool workspaceEmpty: win.workspace !== null && (win.workspace.toplevels?.values?.length ?? 1) === 0
    readonly property bool hidden: win.fullscreen

    readonly property bool wantShown: !win.hidden && (!win.autoHide || win.workspaceEmpty || hover.hovered
        || hot.containsMouse || win.menuApp !== null)
    // Shows at once, hides after a short delay (crossing gaps between icons never flickers).
    property bool shown: false
    onWantShownChanged: {
        if (win.wantShown) { hideDelay.stop(); win.shown = true; }
        else hideDelay.restart();
    }
    Timer { id: hideDelay; interval: win.hidden ? 0 : 450; onTriggered: win.shown = win.wantShown }
    Component.onCompleted: { win.applyExclusion(); win.shown = win.wantShown; }

    // Only the dock (and its menu) takes input; hidden: only the hot zone.
    mask: Region {
        item: win.shown ? hitArea : hot
        Region { item: win.menuApp !== null ? menu : null }
    }

    // Bottom-edge hot zone (2 px; dock width plus some slack).
    MouseArea {
        id: hot
        width: Math.max(dockBg.width + Theme.px(160), Theme.px(240))
        height: Theme.px(2)
        x: Math.round((win.width - width) / 2)
        anchors.bottom: parent.bottom
        hoverEnabled: true
        enabled: !win.hidden
    }

    // Pointer area: the dock plus room for magnified icons above it.
    Item {
        id: hitArea
        x: dockBg.x
        width: dockBg.width
        y: dockBg.y - Math.round(win.iconSize * 0.5)
        height: win.height - y
        HoverHandler { id: hover }
    }

    // Pointer x in the coordinates of the resting layout (see DockItem.restCenter).
    readonly property real pointerX: hover.hovered && win.shown ? hover.point.position.x + hitArea.x - row.restLeft : -1

    // ── Dock body ───────────────────────────────────────────
    GlassPanel {
        id: dockBg
        readonly property real restY: win.height - win.edgeGap - win.dockH
        width: row.width + win.padH * 2
        height: win.dockH
        x: Math.round((win.width - width) / 2)
        radius: Theme.concentric(Theme.radiusLarge, 0)
        shadowBlur: Theme.px(28)
        shadowOffsetY: Theme.px(8)
        // Slide down out of the window when hidden.
        property real slide: win.shown ? 0 : win.dockH + win.edgeGap + Theme.px(12)
        Behavior on slide { enabled: !Theme.reduceMotion; PanelSpring {} }
        y: restY + slide
        opacity: Theme.reduceMotion ? (win.shown ? 1 : 0) : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        visible: slide < win.dockH + win.edgeGap + Theme.px(10) || opacity > 0

        Row {
            id: row
            // Left edge of the resting (unmagnified) row, in window coordinates.
            readonly property real restWidth: win.slots * win.iconSize + (win.slots - 1) * win.spacing
                + (win.firstUnpinned > 0 ? sepW : 0) + sepW
            readonly property real restLeft: Math.round((win.width - restWidth) / 2)
            readonly property real sepW: Theme.px(14)
            x: win.padH
            anchors.bottom: parent.bottom
            anchors.bottomMargin: win.padV + Theme.px(6)
            spacing: win.spacing

            // App grid → launcher
            DockButton {
                baseSize: win.iconSize
                pointerX: win.pointerX
                restCenter: win.iconSize / 2
                glyph: "󰀻"
                label: "Aplikacje"
                dockShown: win.shown
                onClicked: {
                    const v = !ShellState.launcherOpen;
                    ShellState.closeAll();
                    ShellState.launcherOpen = v;
                }
            }

            DockSeparator { height: win.iconSize; width: row.sepW - win.spacing }

            Repeater {
                model: win.apps
                Row {
                    id: slot
                    required property var modelData
                    required property int index
                    spacing: win.spacing
                    // Separator between pinned and running-only apps.
                    DockSeparator {
                        visible: slot.index === win.firstUnpinned && slot.index > 0
                        height: win.iconSize
                        width: row.sepW - win.spacing
                    }
                    DockItem {
                        id: dockItem
                        app: slot.modelData
                        baseSize: win.iconSize
                        pointerX: win.pointerX
                        dockShown: win.shown
                        restCenter: (slot.index + win.extraButtons) * (win.iconSize + win.spacing) + win.iconSize / 2
                            + row.sepW + (win.firstUnpinned > 0 && slot.index >= win.firstUnpinned ? row.sepW : 0)
                        onActivate: win.focusApp(slot.modelData)
                        onLaunch: win.launchApp(slot.modelData)
                        onMenu: win.openMenu(slot.modelData, dockItem)
                    }
                }
            }
        }
    }

    // ── Context menu ────────────────────────────────────────
    property var menuApp: null
    property real menuCenterX: 0
    function openMenu(app, item): void {
        if (win.menuApp === app) { win.menuApp = null; return; }
        win.menuCenterX = item.mapToItem(null, item.width / 2, 0).x;
        win.menuApp = app;
    }
    // Close when the pointer has left the dock and the menu for a moment.
    Timer {
        interval: 700
        running: win.menuApp !== null && !hover.hovered && !menuHover.hovered
        onTriggered: win.menuApp = null
    }
    onAppsChanged: if (win.menuApp && !win.apps.some(a => a.id === win.menuApp.id)) win.menuApp = null

    GlassPanel {
        id: menu
        readonly property var app: win.menuApp
        readonly property var actions: menu.app?.entry ? Array.from(menu.app.entry.actions ?? []).slice(0, 4) : []
        readonly property var items: {
            const a = menu.app;
            if (!a) return [];
            const out = [];
            for (const act of menu.actions) out.push({ label: act.name, icon: "󰐕", run: () => act.execute() });
            if (a.entry && a.windows.length > 0) out.push({ label: "Nowe okno", icon: "󰖲", run: () => a.entry.execute(), sep: menu.actions.length > 0 });
            out.push({ label: a.pinned ? "Odepnij z docka" : "Przypnij do docka", icon: a.pinned ? "󰐄" : "󰐃",
                       run: () => win.setPinned(a, !a.pinned), sep: out.length > 0 });
            if (a.windows.length === 1) out.push({ label: "Zamknij okno", icon: "󰅖", run: () => a.windows[0].close(), danger: true });
            if (a.windows.length > 1) out.push({ label: "Zamknij wszystkie okna (" + a.windows.length + ")", icon: "󰅖",
                                                 run: () => a.windows.slice().forEach(w => w.close()), danger: true });
            return out;
        }
        readonly property bool open: win.menuApp !== null
        motion: true
        shown: menu.open
        originX: win.menuCenterX
        originY: menu.y + menu.height
        radius: Theme.radius
        shadowBlur: Theme.px(24)
        width: Theme.px(248)
        height: menuCol.implicitHeight + Theme.px(12)
        x: Math.round(Math.max(Theme.px(8), Math.min(win.width - width - Theme.px(8), win.menuCenterX - width / 2)))
        y: dockBg.restY - height - Math.round(win.iconSize * 0.45) - Theme.px(8)

        HoverHandler { id: menuHover }

        Column {
            id: menuCol
            x: Theme.px(6)
            y: Theme.px(6)
            width: parent.width - Theme.px(12)

            Text {
                width: parent.width
                leftPadding: Theme.px(10)
                topPadding: Theme.px(4)
                bottomPadding: Theme.px(6)
                text: menu.app?.name ?? ""
                color: Theme.fgDim
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
            }

            Repeater {
                model: menu.items
                Column {
                    id: mi
                    required property var modelData
                    width: menuCol.width
                    Rectangle {
                        visible: mi.modelData.sep === true
                        width: parent.width - Theme.px(16)
                        x: Theme.px(8)
                        height: 1
                        color: Theme.glassEdge
                    }
                    Item { visible: mi.modelData.sep === true; width: 1; height: Theme.px(4) }
                    Rectangle {
                        width: parent.width
                        height: Theme.px(32)
                        radius: Theme.concentric(Theme.radius, Theme.px(6))
                        color: miMouse.containsMouse ? (mi.modelData.danger ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.16) : Theme.surface) : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.pressMs } }
                        scale: miMouse.pressed ? Theme.pressScale : 1
                        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Theme.px(10)
                            spacing: Theme.px(10)
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: mi.modelData.icon
                                color: mi.modelData.danger ? Theme.bad : Theme.accent
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSize
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: mi.modelData.label
                                color: mi.modelData.danger ? Theme.bad : Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                        }
                        MouseArea {
                            id: miMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { mi.modelData.run(); win.menuApp = null; }
                        }
                    }
                }
            }
        }
    }

    // IPC (registered once, by the dock on the first screen): qs -c hyprshell ipc call dock <fn>
    IpcHandler {
        target: "dock"
        enabled: Quickshell.screens.length === 0 || win.screen?.name === Quickshell.screens[0]?.name
        function toggle(): void { Settings.dockEnabled = !Settings.dockEnabled }
        function toggleAutoHide(): void { Settings.dockAutoHide = !Settings.dockAutoHide }
        function pin(id: string): void {
            const cur = Array.from(Settings.dockPinned ?? []);
            if (id !== "" && !cur.includes(id)) Settings.dockPinned = cur.concat([id]);
        }
        function unpin(id: string): void { Settings.dockPinned = Array.from(Settings.dockPinned ?? []).filter(x => x !== id) }
        function pinned(): string { return JSON.stringify(Settings.dockPinned ?? []) }
    }
}
