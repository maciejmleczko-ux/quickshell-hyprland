import QtQuick
import QtTest
import "carousel.js" as CM
import "../../common"

Item {
width: 1600
height: 600
TestCase {
    id: tc
    name: "Carousel"
    when: windowShown

    property var all: Array.from({ length: 20 }, (_, i) => "/w/" + (i < 10 ? "0" : "") + i + ".jpg")

    function live() {
        const out = [];
        for (let i = 0; i < c.children.length; i++) {
            const it = c.children[i];
            if (it.hasOwnProperty("idx") && it.hasOwnProperty("leaving")) out.push(it);
        }
        return out;
    }

    function initTestCase() { c.snap(5); }

    function test_1_reveal() {
        compare(c.reveal, 0);
        c.open = true;
        wait(120);
        verify(c.reveal > 0.1 && c.reveal < 0.6, "mid-reveal " + c.reveal);
        // focused card ahead of far cards
        const cards = live();
        const f = cards.find(x => x.idx === 5), far = cards.find(x => x.idx === 8);
        verify(f.opacity >= far.opacity, "focused leads " + f.opacity + " " + far.opacity);
        wait(500);
        compare(c.reveal, 1);
        const g = CM.card(5, 5, c.m);
        fuzzyCompare(f.x, g.x, 0.5);
        fuzzyCompare(f.scale, 1.04, 0.001);
        // interrupt: close then reopen mid-way
        c.open = false;
        wait(100);
        const mid = c.reveal;
        verify(mid < 1 && mid > 0.3, "closing " + mid);
        c.open = true;
        wait(30);
        verify(c.reveal >= mid, "turned around");
        wait(400);
        compare(c.reveal, 1);
    }

    function test_2_keys_chain() {
        c.currentIndex = 6; wait(30); c.currentIndex = 7; wait(30); c.currentIndex = 8;
        wait(40);
        verify(c.velocity > 0, "velocity kept " + c.velocity);
        wait(900);
        fuzzyCompare(c.position, 8, 0.001);
    }

    function test_3_drag_flick() {
        const y = c.cardHeight / 2;
        mousePress(c, 800, y);
        for (let i = 1; i <= 8; i++) { mouseMove(c, 800 - i * 30, y); wait(10); }
        verify(c.dragging);
        const p = c.position;
        verify(p > 8, "dragged " + p);
        mouseRelease(c, 800 - 240, y);
        verify(!c.dragging);
        verify(c.target >= Math.round(p), "projected " + c.target);
        wait(1200);
        compare(c.position, c.target);
    }

    function test_4_rubber() {
        c.snap(0); wait(20);
        const y = c.cardHeight / 2;
        mousePress(c, 600, y);
        for (let i = 1; i <= 10; i++) { mouseMove(c, 600 + i * 60, y); wait(5); }
        verify(c.position < 0 && c.position > -1.1, "rubber " + c.position);
        wait(150);
        mouseRelease(c, 1200, y);
        wait(1000);
        compare(c.position, 0);
    }

    function test_5_filter_reflow() {
        c.snap(6); wait(50);
        const keep = tc.all.filter((p, i) => i % 3 === 0);   // 0,3,6,9,...
        const before = live().find(x => x.path === tc.all[9]);
        const bx = before.x;
        c.model = keep;
        c.snap(keep.indexOf(tc.all[6]));
        const leaving = live().filter(x => x.leaving);
        verify(leaving.length > 0, "cards leave");
        const kept = live().find(x => x.path === tc.all[9] && !x.leaving);
        verify(kept === before, "delegate kept by path");
        fuzzyCompare(kept.x, bx, 1.0);        // no jump on the frame of the change
        wait(80);
        verify(Math.abs(kept.shift) > 0.01, "gliding");
        wait(1200);
        verify(live().every(x => !x.leaving), "leavers removed");
        const g = CM.card(3, 2, c.m);
        fuzzyCompare(kept.x, g.x, 0.5);
        // no duplicates of an index
        const idxs = live().map(x => x.idx).sort((a, b) => a - b);
        compare(new Set(idxs).size, idxs.length);
    }

    function test_6_wheel() {
        c.model = tc.all; c.snap(4); wait(800);
        mouseWheel(c, 800, 200, 0, -120);
        wait(20);
        compare(c.target, 5);
        // touchpad-like small deltas
        for (let i = 0; i < 10; i++) { mouseWheel(c, 800, 200, 0, -30); wait(8); }
        verify(c.wheeling);
        wait(300);
        verify(!c.wheeling);
        verify(Number.isInteger(c.target));
        wait(1000);
        compare(c.position, c.target);
    }

    function test_7_reduced_motion() {
        Theme.reduceMotion = true;
        c.open = false;
        wait(200);
        compare(c.reveal, 0);
        c.open = true;
        wait(220);
        compare(c.reveal, 1);
        const f = live().find(x => x.idx === c.currentIndex);
        compare(f.scale, 1);                 // no lift, no entrance scale
        compare(f.offset, 0);
        c.model = tc.all.slice(0, 6);
        c.snap(2);
        verify(live().every(x => x.shift === 0), "no glide");
        c.model = tc.all;
        Theme.reduceMotion = false;
    }
}
WallpaperCarousel {
        id: c
        width: 1600
        height: implicitHeight
        cardHeight: 400
        model: tc.all
        open: false
        currentIndex: 5
        onIndexRequested: index => c.currentIndex = index
    }

}
