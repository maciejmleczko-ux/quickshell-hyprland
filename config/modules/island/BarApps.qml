import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../../common"
import "../../services"

// Open apps in the bar, next to the workspace dots – like Waybar's hyprland/workspaces +
// wlr/taskbar, in the shell's look (Settings.barApps, default on).
//
//   left click    focus the app's window (again: the app's next window)
//   middle click  new instance (desktop entry)
//   right click   small menu: Nowe okno · Przypnij do docka (dock enabled only) · Zamknij okno
//   wheel         cycle through the app's windows
//   hover         window title in a small tooltip
//
// Window source: Hyprland.toplevels (HyprlandToplevel, Quickshell.Hyprland IPC). Unlike the
// wlr-foreign-toplevel list the dock uses (ToplevelManager), it knows each window's
// workspace and monitor, which the scope needs:
//   Settings.barAppsScope  "workspace" (default) windows on the monitor's active workspace
//                          "monitor"   every workspace of this monitor
//                          "all"       every window (sorted by workspace)
// Special (scratchpad) workspaces are left out. Each HyprlandToplevel's `wayland` property is
// its wlr-foreign-toplevel handle (the hyprland-toplevel-mapping protocol): app id,
// activate() and close() come from it – the same calls the dock makes, so they work with
// hyprland.conf and hyprland.lua alike. Until that handle is known (or on a compositor
// without the mapping protocol) the app id falls back to the IPC "class" and focus/close to
// the `focuswindow` / `closewindow address:0x…` dispatchers (hyprland.conf syntax).
//
// Desktop entries / icons are resolved like in the dock (DesktopEntries.heuristicLookup on
// the app id → entry icon; unknown ids use the app id as icon name, and AppIcon falls back to
// a letter tile). Settings.barAppsGroup (default on) puts every window of an app under one
// icon with small dots for the window count; off = one icon per window.
//
// Responsive: at most 8 / 6 / 4 icons in tier 3 / 2 / 1 (hidden in tier 0) and never wider
// than `budget`; the rest go into a "+N" chip whose popup lists them.
Row {
    id: root

    required property HyprlandMonitor monitor
    property int tier: 3
    // Width this strip may use (BarLeft gives it what is left after its fixed part).
    property real budget: 100000

    readonly property string scope: Settings.barAppsScope === "monitor" || Settings.barAppsScope === "all"
        ? Settings.barAppsScope : "workspace"
    readonly property bool grouped: Settings.barAppsGroup !== false
    readonly property bool barBottom: Settings.barPosition === "bottom"

    readonly property int slotW: Theme.px(24)
    readonly property int iconSize: Theme.px(17)
    readonly property int chipW: Theme.px(32) // "+N" chip (estimate, for the fit)

    spacing: Theme.px(2)

    function lower(s): string { return (s || "").toString().toLowerCase() }
    function appIdOf(t): string { return (t?.wayland?.appId || t?.lastIpcObject?.class || "").toString() }
    function hyprlandLua(): bool { return Hyprland.usingLua ?? false }

    function focusWindow(t): void {
        if (!t) return;
        if (t.wayland) { t.wayland.activate(); return; }
        if (t.address !== "" && !root.hyprlandLua()) Hyprland.dispatch("focuswindow address:0x" + t.address);
    }
    function closeWindow(t): void {
        if (!t) return;
        if (t.wayland) { t.wayland.close(); return; }
        if (t.address !== "" && !root.hyprlandLua()) Hyprland.dispatch("closewindow address:0x" + t.address);
    }
    // Focused window of the group → the next one; otherwise the first.
    function cycle(app, step: int): void {
        const ws = app.windows;
        if (ws.length === 0) return;
        const i = ws.findIndex(w => w.activated);
        if (i < 0) { root.focusWindow(ws[0]); return; }
        root.focusWindow(ws[((i + step) % ws.length + ws.length) % ws.length]);
    }
    function launch(app): void { if (app.entry) app.entry.execute() }
    function pinToDock(app): void {
        const cur = Array.from(Settings.dockPinned ?? []);
        if (app.entry && !cur.includes(app.entry.id)) Settings.dockPinned = cur.concat([app.entry.id]);
    }
    function isPinned(app): bool {
        if (!app.entry) return false;
        return Array.from(Settings.dockPinned ?? []).some(id => id === app.entry.id || DesktopEntries.byId(id) === app.entry);
    }

    // ── Windows in scope ───────────────────────────────────
    readonly property var windows: {
        const mon = root.monitor;
        const active = mon?.activeWorkspace ?? null;
        const out = [];
        const all = Array.from(Hyprland.toplevels.values);
        for (let i = 0; i < all.length; i++) {
            const t = all[i];
            const ws = t.workspace;
            if (!ws || (ws.name ?? "").startsWith("special:")) continue;
            if (root.scope === "workspace" && ws !== active) continue;
            if (root.scope === "monitor" && ws.monitor !== mon) continue;
            out.push({ t: t, ws: ws.id, i: i });
        }
        // Workspace order (named workspaces have negative ids → last), then opening order.
        if (root.scope !== "workspace")
            out.sort((a, b) => ((a.ws < 0) - (b.ws < 0)) || (a.ws - b.ws) || (a.i - b.i));
        return out.map(o => o.t);
    }

    // ── Groups (apps) ──────────────────────────────────────
    // { key, entry, name, icon, windows: [HyprlandToplevel] }
    readonly property var apps: {
        void DesktopEntries.applications.values; // re-evaluate once entries are (re)loaded
        const list = [];
        const ws = root.windows;
        for (let i = 0; i < ws.length; i++) {
            const t = ws[i];
            const id = root.appIdOf(t);
            const e = id !== "" ? DesktopEntries.heuristicLookup(id) : null;
            const key = !root.grouped ? "w:" + (t.address || i)
                      : e ? "e:" + e.id : "a:" + (id !== "" ? root.lower(id) : (t.address || i));
            let app = list.find(a => a.key === key);
            if (!app) {
                app = { key: key, entry: e,
                        name: e ? (e.name || id) : (id || t.title || "?"),
                        icon: e ? (e.icon || id) : id,
                        windows: [] };
                list.push(app);
            }
            app.windows.push(t);
        }
        return list;
    }

    // ── How many fit ───────────────────────────────────────
    readonly property int tierMax: root.tier >= 3 ? 8 : root.tier === 2 ? 6 : root.tier === 1 ? 4 : 0
    readonly property int fitAll: Math.max(0, Math.floor((root.budget + root.spacing) / (root.slotW + root.spacing)))
    readonly property int shownCount: {
        const n = root.apps.length;
        const cap = Math.min(root.tierMax, root.fitAll);
        if (n <= cap) return n;
        // Overflow: keep room for the "+N" chip.
        const withChip = Math.floor((root.budget - root.chipW) / (root.slotW + root.spacing));
        return Math.max(0, Math.min(root.tierMax - 1, withChip));
    }
    readonly property bool overflow: root.apps.length > root.shownCount
    // The focused app always gets a slot (it takes the last one when it would overflow).
    readonly property var ordered: {
        const list = root.apps.slice();
        const n = root.shownCount;
        const ai = list.findIndex(a => a.windows.some(w => w.activated));
        if (n > 0 && ai >= n) list.splice(n - 1, 0, list.splice(ai, 1)[0]);
        return list;
    }
    readonly property var shownApps: root.ordered.slice(0, root.shownCount)
    readonly property var hiddenApps: root.ordered.slice(root.shownCount)

    visible: Settings.barApps !== false && root.tier > 0 && root.apps.length > 0
        && (root.shownCount > 0 || root.budget >= root.chipW)

    Repeater {
        model: root.shownApps

        Item {
            id: item
            required property var modelData
            readonly property var app: item.modelData
            readonly property var activeWin: item.app.windows.find(w => w.activated) ?? null
            readonly property bool focused: item.activeWin !== null
            readonly property bool urgent: item.app.windows.some(w => w.urgent)
            readonly property int count: item.app.windows.length
            readonly property string tipText: {
                const t = (item.activeWin ?? item.app.windows[0])?.title ?? "";
                const base = t !== "" ? t : item.app.name;
                return item.count > 1 ? base + "  (" + item.count + ")" : base;
            }

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: root.slotW
            implicitHeight: Theme.px(24)

            // Focused: accent-tinted tile; hover: surface.
            Rectangle {
                anchors.fill: parent
                radius: Theme.px(7)
                color: item.focused ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20)
                     : mouse.containsMouse ? Theme.surface : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
            }

            AppIcon {
                id: icon
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round((parent.height - height) / 2) - Theme.px(1)
                size: root.iconSize
                icon: item.app.icon
                name: item.app.name
                opacity: item.focused || mouse.containsMouse ? 1 : 0.62
                scale: mouse.pressed ? Theme.pressScale : 1
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
            }

            // Underline: accent pill for the focused app + a dot per further window (max 3).
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Theme.px(1)
                spacing: Theme.px(2)
                Repeater {
                    model: item.focused ? Math.min(3, item.count) : (item.count > 1 ? Math.min(3, item.count) : 0)
                    Rectangle {
                        required property int index
                        height: Theme.px(2)
                        width: item.focused && index === 0 ? Theme.px(8) : Theme.px(2)
                        radius: height / 2
                        color: item.focused ? Theme.accent : Theme.fgDim
                        Behavior on width { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.05 } }
                    }
                }
            }

            // Urgent window: bad-coloured dot on the icon's corner.
            Rectangle {
                visible: item.urgent
                width: Theme.px(6)
                height: width
                radius: width / 2
                color: Theme.bad
                border.width: 1
                border.color: Theme.islandBg
                x: icon.x + icon.width - width + Theme.px(2)
                y: icon.y - Theme.px(1)
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => {
                    tipDelay.stop();
                    tip.visible = false;
                    if (e.button === Qt.RightButton) root.openMenu(item.app, item);
                    else if (e.button === Qt.MiddleButton) root.launch(item.app);
                    else root.cycle(item.app, 1);
                }
                onWheel: e => root.cycle(item.app, e.angleDelta.y > 0 ? -1 : 1)
                onContainsMouseChanged: {
                    if (mouse.containsMouse) root.hoverTip(item, item.tipText);
                    else root.hoverTip(null, "");
                }
            }
        }
    }

    // "+N": the apps that did not fit; click opens a list of them.
    BarButton {
        id: chip
        anchors.verticalCenter: parent.verticalCenter
        visible: root.overflow && root.budget >= root.chipW
        label: "+" + root.hiddenApps.length
        labelColor: root.hiddenApps.some(a => a.windows.some(w => w.urgent)) ? Theme.bad
                  : root.hiddenApps.some(a => a.windows.some(w => w.activated)) ? Theme.accent : Theme.fgDim
        highlighted: menu.visible && root.menuApp === null
        onClicked: root.openOverflow(chip)
    }

    // ── Tooltip (window title) ─────────────────────────────
    property Item tipItem: null
    property string tipLabel: ""
    function hoverTip(it, text: string): void {
        if (it === null) { tipDelay.stop(); tip.visible = false; root.tipItem = null; return; }
        if (menu.visible) return;
        root.tipLabel = text;
        if (tip.visible && root.tipItem !== it) tip.visible = false;
        root.tipItem = it;
        tipDelay.restart();
    }
    Timer {
        id: tipDelay
        interval: 450
        onTriggered: if (root.tipItem && root.tipLabel !== "") tip.visible = true
    }

    PopupWindow {
        id: tip
        anchor.item: root.tipItem ?? root
        anchor.edges: root.barBottom ? Edges.Top : Edges.Bottom
        anchor.gravity: root.barBottom ? Edges.Top : Edges.Bottom
        color: "transparent"
        implicitWidth: tipBox.width
        implicitHeight: tipBox.height + Theme.gap
        // The tooltip never takes the pointer.
        mask: Region {}

        Rectangle {
            id: tipBox
            y: root.barBottom ? 0 : Theme.gap
            width: Math.min(Theme.px(360), tipTextItem.implicitWidth + Theme.px(18))
            height: Theme.px(26)
            radius: Theme.px(8)
            color: Theme.islandBg
            border.width: 1
            border.color: Theme.surface
            Text {
                id: tipTextItem
                anchors.centerIn: parent
                width: Math.min(implicitWidth, Theme.px(342))
                text: root.tipLabel
                color: Theme.fg
                elide: Text.ElideRight
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }

    // ── Menu (right click) / overflow list ─────────────────
    property var menuApp: null       // null + menu open = overflow list
    property Item menuAnchor: null
    property var menuItems: []

    function openMenu(app, it): void {
        if (menu.visible && root.menuApp && root.menuApp.key === app.key) { menu.visible = false; return; }
        const items = [];
        const active = app.windows.find(w => w.activated) ?? app.windows[0];
        if (app.entry) items.push({ label: "Nowe okno", glyph: "󰖲", run: () => root.launch(app) });
        if (Settings.dockEnabled === true && app.entry && !root.isPinned(app))
            items.push({ label: "Przypnij do docka", glyph: "󰐃", run: () => root.pinToDock(app) });
        items.push({ label: "Zamknij okno", glyph: "󰅖", danger: true, sep: items.length > 0,
                     run: () => root.closeWindow(active) });
        if (app.windows.length > 1)
            items.push({ label: "Zamknij wszystkie okna (" + app.windows.length + ")", glyph: "󰅙", danger: true,
                         run: () => app.windows.slice().forEach(w => root.closeWindow(w)) });
        root.showMenu(app, it, items);
    }
    function openOverflow(it): void {
        if (menu.visible && root.menuApp === null) { menu.visible = false; return; }
        root.showMenu(null, it, root.hiddenApps.map(a => ({
            label: a.name + (a.windows.length > 1 ? "  (" + a.windows.length + ")" : ""),
            app: a, run: () => root.cycle(a, 1)
        })));
    }
    function showMenu(app, it, items: var): void {
        tipDelay.stop();
        tip.visible = false;
        menu.visible = false;
        root.menuApp = app;
        root.menuAnchor = it;
        root.menuItems = items;
        menu.visible = true;
    }
    // An app that went away (or a changed overflow) closes the menu.
    onAppsChanged: if (menu.visible && root.menuApp && !root.apps.some(a => a.key === root.menuApp.key)) menu.visible = false
    onVisibleChanged: if (!root.visible) { menu.visible = false; tip.visible = false; }

    PopupWindow {
        id: menu
        anchor.item: root.menuAnchor ?? root
        anchor.edges: root.barBottom ? Edges.Top : Edges.Bottom
        anchor.gravity: root.barBottom ? Edges.Top : Edges.Bottom
        // Click outside closes it (like the tray overflow popup).
        grabFocus: true
        color: "transparent"
        implicitWidth: menuBox.width
        implicitHeight: menuBox.height + Theme.gap

        Rectangle {
            id: menuBox
            y: root.barBottom ? 0 : Theme.gap
            width: Theme.px(236)
            height: menuCol.implicitHeight + Theme.px(12)
            radius: Theme.px(12)
            color: Theme.islandBg
            border.width: 1
            border.color: Theme.surface

            Column {
                id: menuCol
                x: Theme.px(6)
                y: Theme.px(6)
                width: parent.width - Theme.px(12)

                Text {
                    visible: root.menuApp !== null
                    width: parent.width
                    leftPadding: Theme.px(10)
                    topPadding: Theme.px(4)
                    bottomPadding: Theme.px(6)
                    text: root.menuApp?.name ?? ""
                    color: Theme.fgDim
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.DemiBold
                }

                Repeater {
                    model: root.menuItems
                    Column {
                        id: mi
                        required property var modelData
                        width: menuCol.width
                        Rectangle {
                            visible: mi.modelData.sep === true
                            width: parent.width - Theme.px(16)
                            x: Theme.px(8)
                            height: 1
                            color: Theme.surface
                        }
                        Item { visible: mi.modelData.sep === true; width: 1; height: Theme.px(4) }
                        Rectangle {
                            width: parent.width
                            height: Theme.px(30)
                            radius: Theme.px(7)
                            color: miMouse.containsMouse
                                ? (mi.modelData.danger ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.16) : Theme.surface)
                                : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.pressMs } }
                            scale: miMouse.pressed ? Theme.pressScale : 1
                            Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Theme.px(10)
                                width: parent.width - Theme.px(20)
                                spacing: Theme.px(10)
                                AppIcon {
                                    visible: mi.modelData.app !== undefined
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: root.iconSize
                                    icon: mi.modelData.app?.icon ?? ""
                                    name: mi.modelData.app?.name ?? ""
                                }
                                Text {
                                    visible: mi.modelData.app === undefined
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: mi.modelData.glyph ?? ""
                                    color: mi.modelData.danger ? Theme.bad : Theme.accent
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSize
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - root.iconSize - parent.spacing
                                    text: mi.modelData.label
                                    color: mi.modelData.danger ? Theme.bad
                                         : mi.modelData.app?.windows?.some(w => w.activated) ? Theme.accent : Theme.fg
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                }
                            }
                            MouseArea {
                                id: miMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { mi.modelData.run(); menu.visible = false; }
                            }
                        }
                    }
                }
            }
        }
    }
}
