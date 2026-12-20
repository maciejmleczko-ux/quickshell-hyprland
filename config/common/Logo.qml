import QtQuick
import QtQuick.Shapes

// luashell logo: the mark (a crescent moon – "lua" – cradling a floating Dynamic Island
// pill, on a dark rounded tile) and the wordmark Theme.shellName ("lua" in the gradient).
// Same drawing as assets/logo/luashell-mark.svg (512-unit box, tile at 16…496): the shapes
// below use those coordinates and one Scale maps them to `size`.
//
//   Logo { size: Theme.px(96); wordmark: true }
Item {
    id: root

    property real size: Theme.px(64)       // mark height
    property bool wordmark: true
    property bool vertical: false          // wordmark below the mark instead of next to it
    property color color: Theme.fg
    // Brand gradient (blue → mauve → pink), fixed so the logo looks the same in every theme.
    property color c1: "#89b4fa"
    property color c2: "#cba6f7"
    property color c3: "#f5c2e7"
    // 0..1 – draws the mark in (welcome); 1 = static.
    property real progress: 1

    readonly property real u: root.size / 480          // one SVG unit
    readonly property real p1: Math.max(0, Math.min(1, root.progress * 2))       // tile, moon
    readonly property real p2: Math.max(0, Math.min(1, root.progress * 2 - 0.7)) // island
    readonly property real p3: Math.max(0, Math.min(1, root.progress * 1.6 - 0.6)) // wordmark

    implicitWidth: root.vertical ? Math.max(mark.width, word.implicitWidth)
                                 : mark.width + (root.wordmark ? gap.width + word.implicitWidth : 0)
    implicitHeight: root.vertical ? mark.height + (root.wordmark ? root.size * 0.18 + word.implicitHeight : 0) : root.size

    Item { id: gap; width: root.size * 0.22 }

    Item {
        id: mark
        width: root.size
        height: root.size
        x: root.vertical ? (root.implicitWidth - width) / 2 : 0
        scale: 0.86 + 0.14 * root.p1
        opacity: root.p1

        // 512 × 512 drawing space, scaled to the mark.
        Item {
            width: 512
            height: 512
            x: -16 * root.u
            y: -16 * root.u
            transformOrigin: Item.TopLeft
            scale: root.u

            // Tile
            Rectangle {
                x: 16; y: 16; width: 480; height: 480
                radius: 116
                gradient: Gradient {
                    GradientStop { position: 0; color: "#262637" }
                    GradientStop { position: 1; color: "#11111b" }
                }
                border.width: 2
                border.color: Qt.rgba(1, 1, 1, 0.08)
            }

            Item {
                x: 10; y: -6
                width: 512; height: 512

                // Crescent: circle (232,276) r160 minus circle (318,206) r124.
                Shape {
                    anchors.fill: parent
                    // Multisampled layer at ~1.5× the drawn size (not at 512 units).
                    layer.enabled: root.visible && root.opacity > 0
                    layer.samples: 4
                    layer.smooth: true
                    layer.textureSize: Qt.size(Math.max(48, Math.ceil(512 * root.u * 1.5)), Math.max(48, Math.ceil(512 * root.u * 1.5)))
                    ShapePath {
                        strokeWidth: -1
                        fillGradient: LinearGradient {
                            x1: 100; y1: 150; x2: 330; y2: 440
                            GradientStop { position: 0; color: root.c1 }
                            GradientStop { position: 0.55; color: root.c2 }
                            GradientStop { position: 1; color: root.c3 }
                        }
                        PathSvg { path: "M232.70 116.00A160 160 0 1 0 388.81 307.79A124 124 0 0 1 232.70 116.00Z" }
                    }
                }

                // Island pill floating in the crescent's hollow – grows in from its centre.
                Item {
                    x: 222; y: 172; width: 190; height: 68
                    opacity: root.p2
                    scale: 0.6 + 0.4 * root.p2
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: "#0b0b12"
                    }
                    Rectangle {       // gradient ring
                        anchors.fill: parent
                        radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: root.c1 }
                            GradientStop { position: 0.55; color: root.c2 }
                            GradientStop { position: 1; color: root.c3 }
                        }
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: height / 2
                            color: "#0b0b12"
                        }
                    }
                    Rectangle {       // activity dot
                        x: 21; y: 19; width: 30; height: 30; radius: 15
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: root.c1 }
                            GradientStop { position: 1; color: root.c2 }
                        }
                    }
                    Rectangle { x: 64; y: 27; width: 72; height: 14; radius: 7; color: "#cdd6f4"; opacity: 0.9 }
                    Rectangle { x: 153; y: 27; width: 14; height: 14; radius: 7; color: "#a6e3a1" }
                }

                // Stars
                Repeater {
                    model: [[104, 132, 6, 0.9], [150, 92, 3.5, 0.6], [404, 330, 4.5, 0.55]]
                    Rectangle {
                        required property var modelData
                        x: modelData[0] - modelData[2]; y: modelData[1] - modelData[2]
                        width: modelData[2] * 2; height: width; radius: width / 2
                        color: "#ffffff"
                        opacity: modelData[3] * root.p2
                    }
                }
            }
        }
    }

    Text {
        id: word
        visible: root.wordmark
        x: root.vertical ? (root.implicitWidth - implicitWidth) / 2 : mark.width + gap.width
        y: root.vertical ? mark.height + root.size * 0.18 : (root.size - implicitHeight) / 2
        textFormat: Text.StyledText
        // "lua" in the brand gradient's first two colours, the rest in the text colour.
        readonly property string name: Theme.shellName
        text: name.startsWith("lua")
              ? "<font color=\"" + root.c1 + "\">l</font><font color=\"" + Qt.tint(root.c1, Qt.rgba(root.c2.r, root.c2.g, root.c2.b, 0.5)) + "\">u</font>"
                + "<font color=\"" + root.c2 + "\">a</font>" + name.slice(3)
              : name
        color: root.color
        font.family: Theme.font
        font.pixelSize: root.size * 0.52
        font.weight: Font.Bold
        font.letterSpacing: -0.03 * root.size * 0.52
        opacity: root.p3
    }
}
