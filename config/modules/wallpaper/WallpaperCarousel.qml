import QtQuick
import "../../common"
import "../../services"
import "carousel.js" as CM

// Horizontal carousel of sheared wallpaper cards (the "Tapety" tab of the appearance panel).
//
// The focused card sits in the centre, wide and lifted (scale 1.04, deeper shadow); its
// neighbours get narrower, smaller, darker and a little lower toward the edges and overlap
// like a fanned deck. Everything is computed from a continuous `position` (float index,
// carousel.js), which a damped spring (FrameAnimation, response 0.42 s, ζ 0.88) moves toward
// `target`. Keys, wheel and drag all retarget that one spring and keep its velocity, so
// holding an arrow key or tapping it fast glides instead of stepping.
//
// Drag / flick: the deck follows the pointer 1:1 from where it was grabbed (rubber band past
// the ends); on release the velocity is projected (UIScrollView deceleration 0.998) and the
// deck springs to the nearest card with that velocity. Mouse wheel: one card per notch
// (chained on the spring); touchpad / high-resolution wheels move the deck continuously and
// snap after a short pause. Click on a side card focuses it, click on the focused card =
// activated().
//
// Enter / exit (`open`): a linear Reveal driver; every card maps it through
// carousel.js enterProgress (staggered by distance from the focused card, spring curve) and
// enterCard (fans out of a stack behind the focused card, shear easing in). Closing plays
// the same curves backwards, faster.
//
// Model changes (colour filter, search, recent): delegates are keyed by path. Cards whose
// wallpaper stays glide (spring) from where they were to their new slot, cards that leave
// shrink and fade, new ones grow in. snap() keeps what is on screen and lets the deck glide.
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
    property bool open: true               // drives the staggered enter / exit
    property int hiddenIndex: -1           // card replaced by the apply morph (drawn elsewhere)

    signal indexRequested(int index)       // the user moved the deck / clicked a side card
    signal activated(int index)            // click on the focused card

    readonly property int count: root.model ? root.model.length : 0
    readonly property var m: CM.metrics(Math.max(1, root.width), root.cardHeight, root.portrait)
    readonly property int side: CM.sideCount(root.m)
    readonly property bool moving: root.dragging || root.wheeling || spring.running
    readonly property real reveal: reveal.value
    readonly property bool revealing: reveal.running

    implicitHeight: Math.ceil(root.cardHeight * (1 + root.m.drop * CM.MAX_STEPS))

    property real position: 0
    property real velocity: 0              // cards per second
    property real target: 0
    property bool dragging: false
    property bool wheeling: false
    property int hoveredIndex: -1

    Reveal {
        id: reveal
        open: root.open
        openMs: CM.ENTER.totalMs
        closeMs: Math.round(CM.ENTER.totalMs * 0.6)
    }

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

    // Jump without animation (model replaced, grid → carousel). What is on screen stays put:
    // every card takes the jump into its `shift` and springs back to its slot, so a filter
    // change reads as the deck rearranging itself rather than a cut.
    function snap(i: int): void {
        spring.stop();
        root.velocity = 0;
        const to = root.count > 0 ? root.clampIndex(i) : 0;
        const delta = to - root.position;
        root.target = to;
        if (delta !== 0 && root.visible && root.reveal > 0) {
            for (let k = 0; k < cards.count; k++) {
                const it = cards.itemAt(k);
                if (it && !it.leaving) it.nudge(delta);
            }
        }
        root.position = to;
    }

    onCurrentIndexChanged: if (!root.dragging && !root.wheeling) root.goTo(root.currentIndex)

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

    // Visual rect of card `i` in this item's coordinates (lift scale included, shear not):
    // where the apply morph starts. null when the card has no delegate.
    function cardRect(i: int): var {
        for (let k = 0; k < cards.count; k++) {
            const it = cards.itemAt(k);
            if (!it || it.leaving || it.idx !== i) continue;
            const s = it.scale;
            return { x: it.x + it.width * (1 - s) / 2, y: it.y + it.height * (1 - s) / 2,
                     w: it.width * s, h: it.height * s, skew: it.skew, radius: it.radius };
        }
        return null;
    }

    // ------------------------------------------------------- delegate window --

    readonly property int lo: root.count > 0 ? Math.max(0, Math.floor(root.position) - root.side) : 0
    readonly property int hi: root.count > 0 ? Math.min(root.count - 1, Math.ceil(root.position) + root.side) : -1
    onLoChanged: root.syncWindow()
    onHiChanged: root.syncWindow()
    onModelChanged: root.syncWindow()

    // Slots are keyed by path: { idx, path, leaving, fresh }. Their order in the ListModel
    // does not matter (z is explicit), so the window is kept with a set, not by position.
    ListModel { id: slots }

    property var _seenModel: null
    property double _remapAt: 0

    // The model was replaced: re-index the slots by path. Kept cards glide to the new index
    // (nudge), cards whose wallpaper is gone play their exit and are removed afterwards.
    function _remap(): void {
        const model = root.model || [];
        if (root._seenModel === model) return;
        const first = root._seenModel === null;
        root._seenModel = model;
        if (first) return;
        root._remapAt = Date.now();
        const where = new Map();
        for (let i = 0; i < model.length; i++) if (!where.has(model[i])) where.set(model[i], i);
        const animate = root.visible && root.reveal > 0;
        for (let s = slots.count - 1; s >= 0; s--) {
            const e = slots.get(s);
            if (e.leaving) continue;
            const ni = where.has(e.path) ? where.get(e.path) : -1;
            const it = cards.itemAt(s);
            if (ni < 0) {
                if (animate && it) it.leave();
                else slots.remove(s);
            } else if (ni !== e.idx) {
                if (animate && it) it.nudge(e.idx - ni);
                slots.setProperty(s, "idx", ni);
            }
        }
    }

    function syncWindow(): void {
        root._remap();
        const lo = root.lo, hi = root.hi;
        const have = new Set();
        for (let s = slots.count - 1; s >= 0; s--) {
            const e = slots.get(s);
            if (e.leaving) continue;
            if (e.idx < lo || e.idx > hi) {
                const it = cards.itemAt(s);
                if (it && it.reflowing) continue;      // still gliding: trimmed when it lands
                slots.remove(s);
            } else {
                have.add(e.idx);
            }
        }
        // Cards that show up right after a model change grow in; the ones that simply scroll
        // into the window come from off screen and need no extra motion.
        const fresh = root.visible && root.reveal > 0 && Date.now() - root._remapAt < 400;
        for (let i = lo; i <= hi; i++)
            if (!have.has(i)) slots.append({ idx: i, path: root.model[i] ?? "", leaving: false, fresh: fresh });
    }

    // Remove the slots of cards whose exit has finished (Qt.callLater merges calls, hence
    // no per-card argument).
    function _dropLeavers(): void {
        for (let s = slots.count - 1; s >= 0; s--) {
            const it = cards.itemAt(s);
            if (slots.get(s).leaving && (!it || it.presence <= 0.001)) slots.remove(s);
        }
    }

    Repeater {
        id: cards
        model: slots

        delegate: CarouselCard {
            id: cardItem
            required property int idx
            required property string path
            required property bool leaving
            required property bool fresh
            required property int index

            // Signed distance from the centre in cards. A leaving card is frozen where it was.
            property real shift: 0
            property real frozenD: 0
            readonly property real d: cardItem.leaving ? cardItem.frozenD : cardItem.idx + cardItem.shift - root.position
            readonly property var g: CM.card(root.position + cardItem.d, root.position, root.m)
            // Entrance: staggered progress → geometry between "stacked" and "fanned".
            readonly property real e: Theme.reduceMotion ? 1 : CM.enterProgress(root.reveal, Math.abs(cardItem.d))
            readonly property var a: CM.enterCard(cardItem.g, cardItem.e, root.m)
            // 0 → 1 when a card appears after a filter change; 1 → 0 when it leaves.
            property real presence: cardItem.fresh ? 0 : 1
            readonly property bool reflowing: shiftAnim.running

            x: cardItem.a.x
            y: cardItem.a.y
            width: cardItem.a.w
            height: cardItem.a.h
            z: cardItem.g.z - (cardItem.leaving ? 500 : 0)
            t: cardItem.g.t
            offset: cardItem.d
            skew: cardItem.a.skew
            baseScale: Theme.reduceMotion ? 1
                : cardItem.a.scale * CM.liftAt(cardItem.g.t) * (0.85 + 0.15 * cardItem.presence)
            opacity: cardItem.idx === root.hiddenIndex && !cardItem.leaving ? 0
                : cardItem.a.opacity * cardItem.presence * (Theme.reduceMotion ? root.reveal : 1)
            visible: cardItem.opacity > 0.01
            isCurrent: cardItem.path === Wallpaper.current
            settled: !root.moving && !root.revealing && !cardItem.reflowing
            hovered: root.hoveredIndex === cardItem.idx && !root.dragging
            pressed: mouse.pressed && !root.dragging && root.hoveredIndex === cardItem.idx
            dpr: root.dpr
            fullHeight: root.cardHeight
            radius: Theme.radius

            function nudge(delta: real): void {
                if (Theme.reduceMotion) return;
                shiftAnim.stop();
                cardItem.shift += delta;
                shiftAnim.start();
            }
            function leave(): void {
                cardItem.frozenD = cardItem.d;
                shiftAnim.stop();
                slots.setProperty(cardItem.index, "leaving", true);
            }

            SpringAnimation {
                id: shiftAnim
                target: cardItem
                property: "shift"
                to: 0
                spring: Theme.springStiffness
                damping: Theme.springDampingPanel
                epsilon: 0.002
                onStopped: Qt.callLater(root.syncWindow)
            }
            NumberAnimation {
                id: appearAnim
                target: cardItem
                property: "presence"
                to: 1
                duration: Theme.reduceMotion ? 150 : 280
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                running: cardItem.leaving
                target: cardItem
                property: "presence"
                to: 0
                duration: Theme.reduceMotion ? 120 : 200
                easing.type: Easing.InCubic
                onFinished: Qt.callLater(root._dropLeavers)
            }
            Component.onCompleted: if (cardItem.fresh) appearAnim.start()
        }
    }

    // ----------------------------------------------------------------- input --

    // Card under a point (topmost first); mapToItem applies the shear, so this is exact.
    function indexAt(mx: real, my: real): int {
        let best = -1, bestZ = -1;
        for (let i = 0; i < cards.count; i++) {
            const it = cards.itemAt(i);
            if (!it || !it.visible || it.leaving || it.z <= bestZ) continue;
            const p = root.mapToItem(it, mx, my);
            if (it.contains(p)) { best = it.idx; bestZ = it.z; }
        }
        return best;
    }

    // Velocity (cards / s) from the last ~100 ms of samples; 0 after a pause.
    function releaseVelocity(s: var): real {
        let v = 0;
        if (s.length >= 2) {
            const dt = (s[s.length - 1].t - s[0].t) / 1000;
            if (dt > 0.005) v = (s[s.length - 1].p - s[0].p) / dt;
        }
        if (s.length > 0 && Date.now() - s[s.length - 1].t > 80) v = 0;
        return Math.max(-40, Math.min(40, v));
    }

    function pushSample(s: var, p: real): void {
        const now = Date.now();
        s.push({ t: now, p: p });
        while (s.length > 2 && now - s[0].t > 100) s.shift();
    }

    // Let go of a drag / touchpad scroll: project, snap to a card, keep the velocity.
    function release(samples: var): void {
        const v = root.releaseVelocity(samples);
        const to = CM.projectedIndex(root.position, v, root.count);
        root.velocity = Theme.reduceMotion ? 0 : v;
        root.goTo(to);
        root.indexRequested(to);
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        enabled: root.open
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
                // Grab offset: the deck moves from where it is, by what the pointer moves
                // from here on (no jump by the 6 px threshold).
                mouse.pressX = event.x;
                mouse.startPos = root.position;
                return;
            }
            // 1:1 – a card moves exactly as far as the pointer (pxPerCard), rubber band at the ends.
            root.position = CM.rubberPosition(mouse.startPos - dx / CM.pxPerCard(root.m), root.count);
            root.pushSample(mouse.samples, root.position);
        }

        onReleased: event => {
            if (root.dragging) {
                root.dragging = false;
                root.release(mouse.samples);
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

        // Mouse wheel (multiples of 120): one card per notch, chained on the spring target.
        // Touchpad / hi-res wheel (smaller deltas): the deck follows continuously (120 = one
        // card, rubber band at the ends) and snaps to a card once the deltas stop.
        property real wheelAcc: 0
        property real wheelRaw: 0
        property var wheelSamples: []
        onWheel: event => {
            event.accepted = true;
            if (root.count === 0 || root.dragging) return;
            const d = Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)
                ? event.angleDelta.x : event.angleDelta.y;
            if (d === 0) return;
            if (!root.wheeling && d % 120 === 0) {
                mouse.wheelAcc -= d;
                let steps = 0;
                while (mouse.wheelAcc >= 120) { steps++; mouse.wheelAcc -= 120; }
                while (mouse.wheelAcc <= -120) { steps--; mouse.wheelAcc += 120; }
                if (steps !== 0) root.indexRequested(root.clampIndex(Math.round(root.target) + steps));
                return;
            }
            if (!root.wheeling) {
                spring.stop();
                root.velocity = 0;
                root.wheeling = true;
                mouse.wheelRaw = root.position;
                mouse.wheelSamples = [];
            }
            mouse.wheelRaw = Math.max(-2, Math.min(root.count + 1, mouse.wheelRaw - d / 120));
            root.position = Theme.reduceMotion ? root.clampIndex(Math.round(mouse.wheelRaw))
                                               : CM.rubberPosition(mouse.wheelRaw, root.count);
            root.pushSample(mouse.wheelSamples, root.position);
            wheelSnap.restart();
        }
    }

    // Debounce of the continuous wheel: no delta for 120 ms = the fingers left the touchpad.
    Timer {
        id: wheelSnap
        interval: 120
        onTriggered: {
            if (!root.wheeling) return;
            root.wheeling = false;
            // The samples are ≥ 120 ms old by now: use their own span for the velocity.
            const s = mouse.wheelSamples;
            let v = 0;
            if (s.length >= 2) {
                const dt = (s[s.length - 1].t - s[0].t) / 1000;
                if (dt > 0.005) v = Math.max(-40, Math.min(40, (s[s.length - 1].p - s[0].p) / dt));
            }
            const to = CM.projectedIndex(root.position, v * 0.5, root.count);
            root.velocity = Theme.reduceMotion ? 0 : v;
            root.goTo(to);
            root.indexRequested(to);
        }
    }
}
