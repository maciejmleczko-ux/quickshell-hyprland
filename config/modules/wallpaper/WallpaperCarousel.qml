import QtQuick
import "../../common"
import "../../services"
import "carousel.js" as CM

// Horizontal carousel of sheared wallpaper cards (the "Tapety" tab of the appearance panel).
//
// The focused card sits in the centre and is wide; its neighbours get narrower, smaller and a
// little lower toward the edges and overlap like a fanned deck. Everything is computed from a
// continuous `position` (float index, carousel.js), which a damped spring (FrameAnimation,
// response 0.42 s, ζ 0.88) moves toward `currentIndex`. Retargeting keeps the velocity, so
// holding an arrow key glides instead of stepping.
//
// Drag / flick: the deck follows the pointer 1:1 (rubber band past the ends); on release the
// velocity is projected (UIScrollView deceleration) and the deck springs to the nearest card
// with that velocity. Wheel / touchpad: one card per notch. Click on a side card focuses it,
// click on the focused card = activated().
//
// Only the visible cards ± one get a delegate (a ListModel window that grows / shrinks at the
// ends, so existing cards keep their decoded thumbnails) – fine with thousands of wallpapers.
Item {
    id: root

    property var model: []                 // absolute paths
    property int currentIndex: 0
    property real cardHeight: 400          // height of the focused card
    property bool portrait: false
    property real dpr: 1

    signal indexRequested(int index)       // the user moved the deck / clicked a side card
    signal activated(int index)            // click on the focused card

    readonly property int count: root.model ? root.model.length : 0
    readonly property var m: CM.metrics(Math.max(1, root.width), root.cardHeight, root.portrait)
    readonly property int side: CM.sideCount(root.m)
    readonly property bool moving: root.dragging || spring.running

    implicitHeight: Math.ceil(root.cardHeight * (1 + root.m.drop * CM.MAX_STEPS))

    property real position: 0
    property real velocity: 0              // cards per second
    property real target: 0
    property bool dragging: false
    property int hoveredIndex: -1

    // ---------------------------------------------------------------- motion --

    function clampIndex(i: int): int { return Math.max(0, Math.min(root.count - 1, i)) }

    function goTo(i: int): void {
        if (root.count === 0) return;
        root.target = root.clampIndex(i);
        if (Theme.reduceMotion || !root.visible) {
            spring.stop();
            root.position = root.target;
            root.velocity = 0;
            return;
        }
        // Long jumps (search, filter, Home/End): start just before the target and glide in.
        const dist = root.target - root.position;
        if (Math.abs(dist) > 6) {
            root.position = root.target - Math.sign(dist) * 2.5;
            root.velocity = Math.sign(dist) * 4;
        }
        if (!spring.running) spring.start();
    }

    // Jump without animation (model replaced).
    function snap(i: int): void {
        spring.stop();
        root.velocity = 0;
        root.target = root.count > 0 ? root.clampIndex(i) : 0;
        root.position = root.target;
    }

    onCurrentIndexChanged: if (!root.dragging) root.goTo(root.currentIndex)

    FrameAnimation {
        id: spring
        onTriggered: {
            const r = CM.springStep(root.position, root.velocity, root.target,
                                    Math.min(spring.frameTime, 0.05), 0.42, 0.88);
            root.position = r[0];
            root.velocity = r[1];
            if (Math.abs(root.target - root.position) < 0.001 && Math.abs(root.velocity) < 0.01) {
                root.position = root.target;
                root.velocity = 0;
                spring.stop();
            }
        }
    }

    // ------------------------------------------------------- delegate window --

    readonly property int lo: root.count > 0 ? Math.max(0, Math.floor(root.position) - root.side) : 0
    readonly property int hi: root.count > 0 ? Math.min(root.count - 1, Math.ceil(root.position) + root.side) : -1
    onLoChanged: root.syncWindow()
    onHiChanged: root.syncWindow()
    // A new list keeps the delegates (they bind their path to model[idx]), so cards whose
    // path did not change keep their decoded thumbnail; the window is trimmed to the new count.
    onModelChanged: root.syncWindow()

    function syncWindow(): void {
        const lo = root.lo, hi = root.hi;
        if (hi < lo) { slots.clear(); return; }
        while (slots.count > 0 && slots.get(0).idx < lo) slots.remove(0);
        while (slots.count > 0 && slots.get(slots.count - 1).idx > hi) slots.remove(slots.count - 1);
        if (slots.count === 0) {
            for (let i = lo; i <= hi; i++) slots.append({ idx: i });
            return;
        }
        for (let i = slots.get(0).idx - 1; i >= lo; i--) slots.insert(0, { idx: i });
        for (let i = slots.get(slots.count - 1).idx + 1; i <= hi; i++) slots.append({ idx: i });
    }

    ListModel { id: slots }

    Repeater {
        id: cards
        model: slots

        delegate: CarouselCard {
            id: cardItem
            required property int idx
            readonly property var g: CM.card(cardItem.idx, root.position, root.m)
            x: cardItem.g.x
            y: cardItem.g.y
            width: cardItem.g.w
            height: cardItem.g.h
            z: cardItem.g.z
            t: cardItem.g.t
            opacity: cardItem.g.opacity
            visible: cardItem.opacity > 0.01
            skew: root.m.skew
            path: root.model[cardItem.idx] ?? ""
            isCurrent: cardItem.path === Wallpaper.current
            settled: !root.moving
            hovered: root.hoveredIndex === cardItem.idx && !root.dragging
            pressed: mouse.pressed && !root.dragging && root.hoveredIndex === cardItem.idx
            dpr: root.dpr
            fullHeight: root.cardHeight
            radius: Theme.radius
        }
    }

    // ----------------------------------------------------------------- input --

    // Card under a point (topmost first); mapToItem applies the shear, so this is exact.
    function indexAt(mx: real, my: real): int {
        let best = -1, bestZ = -1;
        for (let i = 0; i < cards.count; i++) {
            const it = cards.itemAt(i);
            if (!it || !it.visible || it.z <= bestZ) continue;
            const p = root.mapToItem(it, mx, my);
            if (it.contains(p)) { best = it.idx; bestZ = it.z; }
        }
        return best;
    }

    // Apple-style rubber band past the first / last card (in cards).
    function rubber(x: real): real { return (1 - 1 / (x * 0.55 + 1)) / 0.55 * 0.6 }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.dragging ? Qt.ClosedHandCursor
                   : root.hoveredIndex >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor

        property real pressX: 0
        property real startPos: 0
        property var samples: []

        onPressed: event => {
            mouse.pressX = event.x;
            mouse.samples = [];
            root.hoveredIndex = root.indexAt(event.x, event.y);
            // Touching a gliding deck catches it (and the next move drags from there).
            if (spring.running) {
                spring.stop();
                root.velocity = 0;
            }
        }

        onPositionChanged: event => {
            if (!mouse.pressed) {
                root.hoveredIndex = root.indexAt(event.x, event.y);
                return;
            }
            const dx = event.x - mouse.pressX;
            if (!root.dragging) {
                if (Math.abs(dx) < Theme.px(6) || root.count === 0) return;
                root.dragging = true;
                mouse.pressX = event.x;
                mouse.startPos = root.position;
                return;
            }
            let p = mouse.startPos - dx / CM.pxPerCard(root.m);
            if (p < 0) p = -root.rubber(-p);
            else if (p > root.count - 1) p = root.count - 1 + root.rubber(p - root.count + 1);
            root.position = p;
            const now = Date.now();
            mouse.samples.push({ t: now, p: p });
            while (mouse.samples.length > 2 && now - mouse.samples[0].t > 100) mouse.samples.shift();
        }

        onReleased: event => {
            if (root.dragging) {
                let v = 0;
                const s = mouse.samples;
                if (s.length >= 2) {
                    const dt = (s[s.length - 1].t - s[0].t) / 1000;
                    if (dt > 0.005) v = (s[s.length - 1].p - s[0].p) / dt;
                }
                // A pause before letting go = no fling.
                if (s.length > 0 && Date.now() - s[s.length - 1].t > 80) v = 0;
                v = Math.max(-40, Math.min(40, v));
                const to = CM.projectedIndex(root.position, v, root.count);
                root.dragging = false;
                root.velocity = Theme.reduceMotion ? 0 : v;
                root.goTo(to);
                root.indexRequested(to);
                return;
            }
            const i = root.indexAt(event.x, event.y);
            if (i < 0) return;
            if (i === root.currentIndex) root.activated(i);
            else root.indexRequested(i);
        }

        onCanceled: {
            if (!root.dragging) return;
            root.dragging = false;
            const to = root.clampIndex(Math.round(root.position));
            root.goTo(to);
            root.indexRequested(to);
        }

        onExited: root.hoveredIndex = -1

        property real wheelAcc: 0
        onWheel: event => {
            const d = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                ? event.angleDelta.x : event.angleDelta.y;
            mouse.wheelAcc -= d;
            let steps = 0;
            while (mouse.wheelAcc >= 120) { steps++; mouse.wheelAcc -= 120; }
            while (mouse.wheelAcc <= -120) { steps--; mouse.wheelAcc += 120; }
            if (steps !== 0 && root.count > 0)
                root.indexRequested(root.clampIndex(Math.round(root.target) + steps));
            event.accepted = true;
        }
    }
}
