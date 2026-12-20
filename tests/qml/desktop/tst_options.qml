import QtQuick
import QtTest
import "../../services"
import "desktop.js" as D

// The options popover builds for every type and writes changes back.
Item {
    id: top
    width: 1400
    height: 900
    Rectangle { anchors.fill: parent; color: "#24273a" }

    WidgetLayer { id: wl; anchors.fill: parent; screenName: "T1"; editing: true }
    WidgetOptions { id: opts; host: wl; x: 900; y: 40 }

    TestCase {
        name: "WidgetOptions"
        when: windowShown
        function test_every_type() {
            const list = D.TYPES.filter(t => t.type !== "github").map((t, i) => D.make(t.type, 0.05, 0.05, []));
            Settings.desktopWidgets = list;
            for (const w of Settings.widgets) {
                opts.wid = w.id;
                wait(30);
                verify(opts.height > 80, w.type + " options height " + opts.height);
            }
            const clock = Settings.widgets.find(w => w.type === "clock-world");
            opts.wid = clock.id;
            opts.setOpt("cities", "Lizbona +0");
            compare(Settings.widgets.find(w => w.id === clock.id).options.cities, "Lizbona +0");
            wait(300);
            if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/options.png");
        }
    }
}
