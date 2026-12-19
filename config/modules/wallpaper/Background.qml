import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Wallpaper for one monitor, drawn on the layer-shell background layer.
// shell.qml creates one per screen (Variants) and sets `screen`.
// Changing Wallpaper.current crossfades from the old image to the new one.
PanelWindow {
    id: win

    color: Theme.bgAlt
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "hyprshell-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property int fadeMs: 600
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

    onWantedChanged: win.request(win.wanted)
    Component.onCompleted: win.request(win.wanted)

    // URLs as we set them (Image.source is a QUrl whose string form may be decoded differently).
    property string frontUrl: ""
    property string backUrl: ""

    function request(url: string): void {
        if (url === "") return;
        if (fade.running) {
            fade.stop();
            win.commit();
        }
        if (url === win.frontUrl && win.frontImage.status !== Image.Error) return;
        if (url === win.backUrl && win.backImage.status === Image.Loading) return;
        const b = win.backImage;
        b.opacity = 0;
        win.backUrl = url;
        b.source = url;
        win.checkBack();
    }

    // Called whenever the back image's status changes.
    function checkBack(): void {
        const b = win.backImage;
        if (win.backUrl === "") return;
        if (b.status === Image.Ready) {
            if (!fade.running) {
                fade.target = b;
                fade.start();
            }
        } else if (b.status === Image.Error) {
            console.warn("hyprshell: cannot load wallpaper", win.backUrl, "- using the default one");
            if (win.backUrl !== win.fallback) {
                win.backUrl = win.fallback;
                b.source = win.fallback;
            }
        }
    }

    // Fade finished: the back image becomes the front one and the old one is released.
    function commit(): void {
        const oldFront = win.frontImage;
        const newFront = win.backImage;
        newFront.opacity = 1;
        win.frontUrl = win.backUrl;
        win.backUrl = "";
        win.front = win.front === 0 ? 1 : 0;
        oldFront.opacity = 0;
        oldFront.source = "";
    }

    NumberAnimation {
        id: fade
        property: "opacity"
        from: 0
        to: 1
        duration: win.fadeMs
        easing.type: Easing.InOutQuad
        onFinished: win.commit()
    }

    Image {
        id: imgA
        anchors.fill: parent
        z: win.front === 0 ? 0 : 1
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize: win.decodeSize
        opacity: 0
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
        opacity: 0
        onStatusChanged: if (win.backImage === imgB) win.checkBack()
    }
}
