import QtQuick
import Quickshell.Widgets
import "../../common"

// Vinyl record: album art as the centre label, grooves, spindle hole, a static light sheen
// and a radial ring of spectrum bars (cava) around the disc.
//
// Spins at 33⅓ rpm while `playing`; on pause `speed` eases down to 0 so the record coasts
// to a stop (and spins up again on play). Theme.reduceMotion: no rotation.
Item {
    id: root

    property string art: ""
    property bool playing: false
    // false while the panel is closing / hidden: the frame loop stops.
    property bool running: true
    // Spectrum values 0..1 (Cava.values). Mirrored around the ring.
    property var levels: []
    property bool showRing: true

    // The disc leaves room for the ring around it.
    readonly property real discSize: Math.round(Math.min(width, height) * (root.showRing ? 0.76 : 0.98))
    readonly property real labelSize: Math.round(root.discSize * 0.56)

    // 0 = stopped, 1 = full speed.
    property real speed: root.playing ? 1 : 0
    Behavior on speed {
        NumberAnimation {
            duration: root.playing ? 700 : 1600
            easing.type: root.playing ? Easing.OutCubic : Easing.OutQuad
        }
    }

    FrameAnimation {
        running: root.running && root.speed > 0.001 && !Theme.reduceMotion && root.visible
        // 33⅓ rpm = 200°/s.
        onTriggered: spinner.rotation = (spinner.rotation + 200 * root.speed * frameTime) % 360
    }

    // ── Spectrum ring ───────────────────────────────────────
    Item {
        id: ring
        anchors.fill: parent
        visible: root.showRing
        readonly property int count: 72
        readonly property real inner: root.discSize / 2 + Theme.px(5)
        readonly property real maxLen: Math.max(Theme.px(6), Math.min(root.width, root.height) / 2 - ring.inner - Theme.px(2))

        Repeater {
            model: ring.count
            Item {
                required property int index
                anchors.fill: parent
                rotation: index * 360 / ring.count
                // Mirror the bars: low frequencies at the top, both halves symmetrical.
                readonly property int half: ring.count / 2
                readonly property int bin: {
                    const n = root.levels ? root.levels.length : 0;
                    if (n === 0) return -1;
                    const i = index < half ? index : ring.count - 1 - index;
                    return Math.min(n - 1, Math.floor(i * n / half));
                }
                readonly property real v: bin >= 0 ? (root.levels[bin] ?? 0) : 0

                Rectangle {
                    width: Theme.px(3)
                    radius: width / 2
                    height: Theme.px(3) + v * ring.maxLen
                    x: parent.width / 2 - width / 2
                    y: parent.height / 2 - ring.inner - height
                    antialiasing: true
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.35 + 0.65 * v)
                }
            }
        }
    }

    // ── Disc ────────────────────────────────────────────────
    Item {
        id: disc
        width: root.discSize
        height: root.discSize
        anchors.centerIn: parent

        // Soft drop shadow (a darker, slightly larger disc behind).
        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: Theme.px(3)
            width: parent.width + Theme.px(4)
            height: width
            radius: width / 2
            color: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.22)
        }

        Item {
            id: spinner
            anchors.fill: parent

            // Vinyl, faintly tinted by the theme accent.
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.tint("#0d0d0f", Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.07))
                antialiasing: true
            }

            // Grooves.
            Repeater {
                model: 9
                Rectangle {
                    required property int index
                    readonly property real f: 0.62 + index * 0.042
                    anchors.centerIn: parent
                    width: Math.round(root.discSize * f)
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, index % 3 === 0 ? 0.07 : 0.035)
                    antialiasing: true
                }
            }

            // Label: album art, or an accent label with a note glyph.
            ClippingRectangle {
                anchors.centerIn: parent
                width: root.labelSize
                height: width
                radius: width / 2
                color: Theme.accent

                Text {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: "󰎆"
                    color: Theme.bg
                    font.family: Theme.fontMono
                    font.pixelSize: Math.round(root.labelSize * 0.34)
                }

                Image {
                    id: art
                    anchors.fill: parent
                    source: root.art
                    visible: art.status === Image.Ready
                    asynchronous: true
                    cache: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: Math.max(64, Math.round(root.labelSize * 1.5))
                    sourceSize.height: Math.max(64, Math.round(root.labelSize * 1.5))
                    opacity: art.status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.fadeInMs } }
                }
            }

            // Thin dark ring where the label meets the vinyl.
            Rectangle {
                anchors.centerIn: parent
                width: root.labelSize + 2
                height: width
                radius: width / 2
                color: "transparent"
                border.width: Theme.px(2)
                border.color: Qt.rgba(0, 0, 0, 0.55)
                antialiasing: true
            }
        }

        // Static sheen: light catching the grooves, does not rotate with the record.
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            rotation: -35
            antialiasing: true
            gradient: Gradient {
                GradientStop { position: 0.00; color: Qt.rgba(1, 1, 1, 0.00) }
                GradientStop { position: 0.30; color: Qt.rgba(1, 1, 1, 0.07) }
                GradientStop { position: 0.42; color: Qt.rgba(1, 1, 1, 0.00) }
                GradientStop { position: 0.62; color: Qt.rgba(1, 1, 1, 0.00) }
                GradientStop { position: 0.74; color: Qt.rgba(1, 1, 1, 0.05) }
                GradientStop { position: 1.00; color: Qt.rgba(1, 1, 1, 0.00) }
            }
        }

        // Spindle hole (the panel shows through).
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(Theme.px(6), Math.round(root.discSize * 0.045))
            height: width
            radius: width / 2
            color: Theme.bg
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.5)
        }
    }
}
