import QtQuick
import QtTest
import "../../services"

Item {
    width: 400; height: 300
    Background { id: bg; width: 400; height: 300 }

    TestCase {
        name: "Background"
        when: windowShown

        function settle() { tryVerify(() => !bg.active && bg.backUrl === "", 3000) }
        function shown() { return bg.frontUrl }

        function test_1_startup() {
            settle();
            compare(shown(), "file://@IMG@/0.ppm");
            compare(bg.frontImage.opacity, 1);
        }
        function test_2_modes() {
            for (const m of ["zoom", "fade", "wipe", "none"]) {
                Settings.wallpaperTransition = m;
                const next = Wallpaper.current.endsWith("1.ppm") ? "@IMG@/2.ppm" : "@IMG@/1.ppm";
                Wallpaper.current = next;
                if (m !== "none") {
                    tryVerify(() => bg.active, 1000, "started " + m);
                    compare(bg.transitionMode, m);
                    wait(200);
                    verify(bg.progress > 0 && bg.progress < 1, m + " mid " + bg.progress);
                }
                settle();
                compare(shown(), "file://" + next, m);
                compare(bg.frontImage.opacity, 1);
                compare(bg.frontImage.scale, 1);
                compare(bg.backImage.opacity, 0);
            }
        }
        function test_3_rapid_changes() {
            Settings.wallpaperTransition = "zoom";
            Wallpaper.current = "@IMG@/3.ppm";
            tryVerify(() => bg.active, 1000);
            wait(150);
            Wallpaper.current = "@IMG@/0.ppm";
            wait(10);
            Wallpaper.current = "@IMG@/2.ppm";      // the newest wins, 0 is skipped
            settle();
            compare(shown(), "file://@IMG@/2.ppm");
            compare(bg.frontImage.opacity, 1);
            compare(bg.backImage.opacity, 0);
            compare(bg.pendingUrl, "");
        }
        function test_4_wipe_origin() {
            Settings.wallpaperTransition = "wipe";
            Wallpaper.origin = { x: 0.25, y: 0.5 };
            Wallpaper.current = "@IMG@/1.ppm";
            tryVerify(() => bg.active, 1000);
            compare(bg.originX, 100);
            compare(bg.originY, 150);
            settle();
            compare(shown(), "file://@IMG@/1.ppm");
        }
    }
}
