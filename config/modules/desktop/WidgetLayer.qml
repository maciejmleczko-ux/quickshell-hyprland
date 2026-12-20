import QtQuick
import QtQml.Models
import Quickshell
import "../../common"
import "../../services"
import "desktop.js" as D

// All desktop widgets of one monitor (Settings.widgets filtered by screen), as WidgetFrames.
// Used twice: by DesktopWidgets (bottom layer, always drawn) and by DesktopEditor (overlay,
// `editing: true`). Delegates are kept per widget id (ListModel synced by id), so saving a
// position doesn't rebuild every widget.
Item {
    id: wl

    property string screenName: ""
    property bool editing: false
    // False while the desktop is covered by windows: widgets pause timers and sampling.
    property bool live: true
    // Screen size factor (shorter side / 1080, clamped), like the old clock.
    readonly property real screenSc: Math.max(0.7, Math.min(1.6, Math.min(wl.width, wl.height) / 1080))
    readonly property bool multiScreen: Quickshell.screens.length > 1

    // Widget whose options popover is open (editor).
    property string selectedId: ""
    signal optionsRequested(Item frame, string wid)

    // Alignment guides shown while dragging (px in this item).
    property var guideX: []
    property var guideY: []
    readonly property real gridStep: Math.max(16, Math.round(Math.min(wl.width, wl.height) / 36))

    readonly property var list: D.forScreen(Settings.widgets, wl.screenName)
    readonly property var byId: {
        const m = {};
        for (const w of wl.list) m[w.id] = w;
        return m;
    }

    // Input regions of the frames (DesktopWidgets' mask).
    property var frames: []

    // ── Geometry ────────────────────────────────────────────
    function fracToX(f: real, w: real): real {
        return Math.round(Math.max(0, Math.min(wl.width - w, (isNaN(f) ? 0.5 : f) * wl.width)));
    }
    function fracToY(f: real, h: real): real {
        return Math.round(Math.max(0, Math.min(wl.height - h, (isNaN(f) ? 0.5 : f) * wl.height)));
    }
    function xToFrac(x: real): real { return wl.width > 0 ? Math.round(x / wl.width * 10000) / 10000 : 0 }
    function yToFrac(y: real): real { return wl.height > 0 ? Math.round(y / wl.height * 10000) / 10000 : 0 }

    function rectsExcept(wid: string): var {
        const out = [];
        for (const f of wl.frames) if (f.wid !== wid && f.visible) out.push({ x: f.x, y: f.y, w: f.width, h: f.height });
        return out;
    }
    // Snapped position for a frame dragged to (x, y); updates the guides.
    function snapMove(frame: Item, x: real, y: real): var {
        const r = D.snap(x, y, frame.width, frame.height, wl.width, wl.height,
                         wl.gridStep, Theme.px(8), wl.rectsExcept(frame.wid));
        wl.guideX = r.guideX;
        wl.guideY = r.guideY;
        return r;
    }
    function clearGuides(): void { wl.guideX = []; wl.guideY = []; }

    // ── Changes (written to settings.json) ──────────────────
    function save(wid: string, patch: var): void {
        Settings.desktopWidgets = D.update(Settings.widgets, wid, patch);
    }
    function removeWidget(wid: string): void {
        if (wl.selectedId === wid) wl.selectedId = "";
        Settings.desktopWidgets = D.remove(Settings.widgets, wid);
    }
    // Adds a widget of `type`; (px, py) = top-left in this item, or a free spot when NaN.
    // Returns its id.
    function addWidget(type: string, px: real, py: real): string {
        const info = D.typeInfo(type);
        if (!info) return "";
        const sz = Theme.uiScale * wl.screenSc;
        const w = info.w * sz, h = info.h * sz;
        let fx, fy;
        if (isNaN(px) || isNaN(py)) {
            const spot = D.freeSpot(w, h, wl.width, wl.height, wl.rectsExcept(""));
            fx = spot.x;
            fy = spot.y;
        } else {
            const r = D.snap(px, py, w, h, wl.width, wl.height, wl.gridStep, Theme.px(8), wl.rectsExcept(""));
            fx = wl.xToFrac(r.x);
            fy = wl.yToFrac(r.y);
        }
        const all = Settings.widgets;
        const n = D.make(type, fx, fy, all, { screen: wl.multiScreen ? wl.screenName : null });
        Settings.desktopWidgets = all.concat([n]);
        return n.id;
    }

    // ── Delegates by id ─────────────────────────────────────
    ListModel { id: frameModel }
    function sync(): void {
        const ids = wl.list.map(w => w.id);
        for (let i = frameModel.count - 1; i >= 0; i--)
            if (ids.indexOf(frameModel.get(i).wid) < 0) frameModel.remove(i);
        const have = [];
        for (let i = 0; i < frameModel.count; i++) have.push(frameModel.get(i).wid);
        for (const id of ids) if (have.indexOf(id) < 0) frameModel.append({ wid: id });
    }
    onListChanged: wl.sync()
    Component.onCompleted: wl.sync()

    Repeater {
        id: rep
        model: frameModel
        delegate: WidgetFrame {
            host: wl
        }
        onItemAdded: (index, item) => wl.frames = wl.frames.concat([item])
        onItemRemoved: (index, item) => wl.frames = wl.frames.filter(f => f !== item)
    }
}
