import QtQuick
import QtTest
import "../../services"
import "desktop.js" as D

// Every widget type (but GitHub, which needs the network service) inside a WidgetLayer:
// loads, has a size, follows its options; snapping, add / remove, editor chrome.
Item {
    id: top
    width: 2560
    height: 1440

    Rectangle { anchors.fill: parent; color: "#24273a" }

    WidgetLayer {
        id: wl
        anchors.fill: parent
        screenName: "T1"
    }

    GallerySheet {
        id: gallery
        space: top
        width: 1180
        x: 690
        y: 1440 - fullH - 24
        visible: false
    }

    TestCase {
        name: "DesktopWidgets"
        when: windowShown

        function layout(): var {
            const types = D.TYPES.filter(t => t.type !== "github");
            const out = [];
            let x = 0.02, y = 0.06, rowH = 0;
            for (const t of types) {
                const w = t.w / 2560, h = t.h / 1440;
                if (x + w > 0.98) { x = 0.02; y += rowH + 0.03; rowH = 0; }
                out.push(D.make(t.type, x, y, out));
                x += w + 0.015;
                rowH = Math.max(rowH, h);
            }
            return out;
        }

        function test_1_all_types_load() {
            Settings.desktopWidgets = layout();
            tryCompare(wl.frames, "length", D.TYPES.length - 1, 3000);
            for (const f of wl.frames) {
                verify(f.content !== null, f.w.type + " loaded");
                verify(f.width > 20 && f.height > 20, f.w.type + " has a size " + f.width + "x" + f.height);
                verify(f.visible || f.content.hidden, f.w.type + " visible");
            }
            wait(1200); // springs, flip clocks
            if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/widgets-all.png");
        }

        function test_2_options_and_scale() {
            const id = Settings.widgets.find(w => w.type === "clock-digital").id;
            const f = wl.frames.find(fr => fr.wid === id);
            const w0 = f.width;
            wl.save(id, { scale: 1.5 });
            tryVerify(() => Math.abs(f.width - w0 * 1.5) < w0 * 0.08, 1000, "scaled width " + f.width + " vs " + w0);
            wl.save(id, { options: { seconds: true } });
            compare(Settings.widgets.find(w => w.id === id).options.seconds, true);
            compare(Settings.widgets.find(w => w.id === id).options.h24, true, "other options kept");
        }

        function test_3_snap_and_move() {
            const f = wl.frames[0];
            const p = wl.snapMove(f, 1280 - f.width / 2 + 3, 401);
            compare(p.x, 1280 - f.width / 2, "centre snap");
            compare(wl.guideX.length, 1);
            wl.clearGuides();
            wl.save(f.wid, { x: wl.xToFrac(p.x), y: wl.yToFrac(p.y) });
            tryCompare(f, "x", p.x);
        }

        function test_4_add_remove() {
            const n = Settings.widgets.length;
            const id = wl.addWidget("note", NaN, NaN);
            compare(Settings.widgets.length, n + 1);
            tryCompare(wl.frames, "length", n + 1);
            wl.removeWidget(id);
            compare(Settings.widgets.length, n);
            tryCompare(wl.frames, "length", n);
            // Delegates are kept when another widget changes.
            const first = wl.frames[0];
            wl.save(wl.frames[1].wid, { x: 0.5 });
            verify(wl.frames[0] === first);
        }

        function test_5_editor_chrome() {
            wl.editing = true;
            wait(300);
            if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/widgets-editing.png");
            wl.editing = false;
        }

        function test_6_gallery_groups() {
            gallery.visible = true;
            for (let i = 0; i < D.GROUPS.length; i++) {
                gallery.groupIndex = i;
                wait(400);
                if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/gallery-" + D.GROUPS[i].id + ".png");
            }
            gallery.visible = false;
        }
    }
}
