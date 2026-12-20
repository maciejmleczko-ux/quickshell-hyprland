import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"

// Wallpaper for one monitor, drawn on the layer-shell background layer.
// shell.qml creates one per screen (Variants) and sets `screen`.
//
// Changing Wallpaper.current – from the picker, the slideshow, IPC or a keybind – plays the
// transition chosen in Settings.wallpaperTransition over the old image:
//   "zoom" (default) – the new image fades in while settling from 1.04 to 1.0,
//   "fade"           – plain cross-fade,
//   "wipe"           – a circle grows from the point the change came from (the applied card
//                      of the picker, see Wallpaper.setFrom) or from the screen centre,
//   "none"           – instant swap.
// With Theme.reduceMotion every mode is a 150 ms cross-fade.
//
// Two images: the front one is shown, the back one decodes the next wallpaper and is drawn on
// top while `progress` runs 0 → 1; then the roles swap and the old image is released. A new
// change during a transition never cuts: the running one finishes quickly from its current
// progress, then the newest requested wallpaper follows (intermediate ones are skipped).
PanelWindow {
    id: win

    color: Theme.bgAlt
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "hyprshell-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property string mode: {
        if (Theme.reduceMotion) return "fade";
        const m = Settings.wallpaperTransition;
        return ["fade", "zoom", "wipe", "none"].indexOf(m) >= 0 ? m : "zoom";
    }
    readonly property int durationMs: Theme.reduceMotion ? 150
        : ({ fade: 600, zoom: 700, wipe: 750, none: 0 })[win.mode]

    // Decode size in physical pixels. win.width/height are logical (after Hyprland's scale
    // and rotation: a 1080p monitor with `transform, 1` is 1080×1920 here). Qt multiplies
    // Image.sourceSize by the device pixel ratio only for scalable formats (SVG), so for
    // JPEG/PNG we do it ourselves – otherwise a 4K monitor at scale 2 would get a
    // 1920×1080 decode. PreserveAspectCrop + both sides set = the image is decoded just
    // big enough to cover the screen and centre-cropped (portrait monitors included).
    readonly property real dpr: win.devicePixelRatio > 0 ? win.devicePixelRatio : (win.screen?.devicePixelRatio ?? 1)
    readonly property size decodeSize: Qt.size(Math.ceil(win.width * win.dpr), Math.ceil(win.height * win.dpr))
    // Wait for the state file and the real surface size (sourceSize) before loading anything.
    readonly property string wanted: Wallpaper.ready && win.width > 0 ? Wallpaper.toUrl(Wallpaper.current) : ""
    readonly property string fallback: Wallpaper.toUrl(Wallpaper.defaultWallpaper)

    // Index of the image currently shown (0 = imgA, 1 = imgB); the other one loads the next wallpaper.
    property int front: 0
    readonly property Image frontImage: front === 0 ? imgA : imgB
    readonly property Image backImage: front === 0 ? imgB : imgA

    // Transition state: `active` from the moment the back image is ready until commit().
    property bool active: false
    property real progress: 0
    property string transitionMode: "zoom"     // mode latched when the transition started
    property real originX: win.width / 2       // wipe centre (px)
    property real originY: win.height / 2
    // Newest wallpaper requested while a transition was running.
    property string pendingUrl: ""
    property bool firstImage: true             // the first wallpaper after startup just fades in

    onWantedChanged: win.request(win.wanted)
    Component.onCompleted: win.request(win.wanted)

    // URLs as we set them (Image.source is a QUrl whose string form may be decoded differently).
    property string frontUrl: ""
    property string backUrl: ""

    function request(url: string): void {
        if (url === "") return;
        if (win.active) {
            // Interrupt from where it is: finish the running transition fast, then go on.
            win.pendingUrl = url === win.backUrl ? "" : url;
            if (win.pendingUrl !== "") win.hurry();
            return;
        }
        win.pendingUrl = "";
        if (url === win.frontUrl && win.frontImage.status !== Image.Error) {
            // Back to the shown wallpaper before the next one finished decoding.
            if (win.backUrl !== "") { win.backImage.source = ""; win.backUrl = ""; }
            return;
        }
        if (url === win.backUrl && win.backImage.status === Image.Loading) return;
        // Where the change came from (the picker's card) – only for this monitor and only fresh.
        const o = Wallpaper.originFor(win.screen?.name ?? "");
        win.originX = o ? o.x * win.width : win.width / 2;
        win.originY = o ? o.y * win.height : win.height / 2;
        win.backUrl = url;
        win.backImage.source = url;
        win.checkBack();
    }

    // Called whenever the back image's status changes.
    function checkBack(): void {
        const b = win.backImage;
        if (win.backUrl === "" || win.active) return;
        if (b.status === Image.Ready) {
            win.transitionMode = win.firstImage && win.mode !== "none" ? "fade" : win.mode;
            win.firstImage = false;
            if (win.transitionMode === "none" || win.durationMs <= 0) {
                win.active = true;
                win.commit();
                return;
            }
            win.progress = 0;
            win.active = true;
            anim.duration = win.durationMs;
            anim.from = 0;
            anim.start();
        } else if (b.status === Image.Error) {
            console.warn("hyprshell: cannot load wallpaper", win.backUrl, "- using the default one");
            if (win.backUrl !== win.fallback) {
                win.backUrl = win.fallback;
                b.source = win.fallback;
            } else {
                win.backUrl = "";
            }
        }
    }

    // Finish the running transition in ≤ 200 ms, starting from the current progress.
    function hurry(): void {
        if (!anim.running) return;
        const p = win.progress;
        anim.stop();
        anim.from = p;
        anim.duration = Math.max(60, Math.round(200 * (1 - p)));
        anim.start();
    }

    // Transition finished: the back image becomes the front one and the old one is released.
    function commit(): void {
        const oldFront = win.frontImage;
        win.frontUrl = win.backUrl;
        win.backUrl = "";
        win.front = win.front === 0 ? 1 : 0;
        win.active = false;
        win.progress = 0;
        oldFront.source = "";
        if (win.pendingUrl !== "") {
            const next = win.pendingUrl;
            win.pendingUrl = "";
            win.request(next);
        }
    }

    NumberAnimation {
        id: anim
        target: win
        property: "progress"
        to: 1
        easing.type: Easing.Linear
        onFinished: if (win.active) win.commit()
    }

    // Per-mode shaping of the linear progress.
    function easeInOut(p: real): real { return p < 0.5 ? 2 * p * p : 1 - Math.pow(-2 * p + 2, 2) / 2 }
    function easeOut(p: real): real { return 1 - Math.pow(1 - p, 3) }
    readonly property real backOpacity: {
        if (!win.active) return 0;
        switch (win.transitionMode) {
        case "zoom": return win.easeOut(Math.min(1, win.progress / 0.75));
        case "wipe": return 1;                       // drawn through the circular clip below
        default: return win.easeInOut(win.progress);
        }
    }
    readonly property real backScale: win.active && win.transitionMode === "zoom"
        ? 1.04 - 0.04 * win.easeOut(win.progress) : 1
    readonly property bool wiping: win.active && win.transitionMode === "wipe"

    Image {
        id: imgA
        anchors.fill: parent
        z: win.front === 0 ? 0 : 1
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize: win.decodeSize
        opacity: win.front === 0 ? (win.frontUrl !== "" ? 1 : 0) : win.backOpacity
        scale: win.front === 0 ? 1 : win.backScale
        onStatusChanged: if (win.backImage === imgA) win.checkBack()
    }

    Image {
        id: imgB
        anchors.fill: parent
        z: win.front === 1 ? 0 : 1
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize: win.decodeSize
        opacity: win.front === 1 ? (win.frontUrl !== "" ? 1 : 0) : win.backOpacity
        scale: win.front === 1 ? 1 : win.backScale
        onStatusChanged: if (win.backImage === imgB) win.checkBack()
    }

    // Wipe: the back image is drawn (through a ShaderEffectSource that hides the original)
    // inside a circle growing from (originX, originY) to the farthest corner. The content is
    // counter-positioned, so the picture stays put and only the circle grows. Exists only
    // while a wipe runs.
    Loader {
        z: 2
        active: win.wiping
        anchors.fill: parent
        sourceComponent: Item {
            readonly property real maxR: Math.max(
                Math.hypot(win.originX, win.originY),
                Math.hypot(win.width - win.originX, win.originY),
                Math.hypot(win.originX, win.height - win.originY),
                Math.hypot(win.width - win.originX, win.height - win.originY)) + 2
            readonly property real r: Math.max(0.5, maxR * win.easeInOut(win.progress))

            ClippingRectangle {
                x: win.originX - parent.r
                y: win.originY - parent.r
                width: parent.r * 2
                height: parent.r * 2
                radius: parent.r
                color: "transparent"
                // Softens the first frames, when the circle is still small.
                opacity: Math.min(1, win.progress * 5)

                ShaderEffectSource {
                    x: -parent.x
                    y: -parent.y
                    width: win.width
                    height: win.height
                    sourceItem: win.backImage
                    hideSource: true
                    live: false
                    // A touch of zoom inside the circle, settling as it grows.
                    scale: 1.02 - 0.02 * win.easeOut(win.progress)
                }
            }
        }
    }
}
