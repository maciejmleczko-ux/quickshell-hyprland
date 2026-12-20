import QtQuick
import "../../common"

// Linear 0 ↔ 1 driver of a choreographed enter / exit (the Tapety stage, the carousel deck).
// `value` runs toward `open ? 1 : 0` at a constant rate – openMs for the full way in, closeMs
// (≈ 60 %) for the way out – and reversing mid-way simply turns around at the current value,
// so a re-open during the exit continues from where things are. Consumers shape it
// (carousel.js enterProgress / lateProgress): the stagger and the spring curve live there,
// which keeps exit = entrance played backwards.
// With Theme.reduceMotion both directions take ≤ 150 ms and consumers only cross-fade.
Item {
    id: root

    property bool open: false
    property real openMs: 440
    property real closeMs: 264
    property real value: 0
    readonly property bool running: anim.running
    readonly property real effectiveOpenMs: Theme.reduceMotion ? 150 : root.openMs
    readonly property real effectiveCloseMs: Theme.reduceMotion ? 120 : root.closeMs

    visible: false

    onOpenChanged: if (root.value !== (root.open ? 1 : 0)) anim.start()

    // Jump to the end state (no animation).
    function settle(): void {
        anim.stop();
        root.value = root.open ? 1 : 0;
    }

    FrameAnimation {
        id: anim
        onTriggered: {
            const target = root.open ? 1 : 0;
            // frameTime is 0 on the first frame; cap long frames so a hitch doesn't skip the motion.
            const dt = Math.min(anim.frameTime, 0.05) * 1000;
            const step = dt / (root.open ? root.effectiveOpenMs : root.effectiveCloseMs);
            const v = root.value + (target > root.value ? step : -step);
            if ((target === 1 && v >= 1) || (target === 0 && v <= 0)) {
                root.value = target;
                anim.stop();
            } else {
                root.value = v;
            }
        }
    }
}
