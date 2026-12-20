import QtQuick

// Shell logo: a geometric mark (an island pill floating over a rounded tile, with two
// workspace dots) and the wordmark Theme.shellName. Placeholder until the real logo lands:
// replace the `mark` Item and keep the properties.
//
//   Logo { size: Theme.px(96); wordmark: true }
Item {
    id: root

    property real size: Theme.px(64)       // mark height
    property bool wordmark: true
    property bool vertical: false          // wordmark below the mark instead of next to it
    property color color: Theme.fg
    property color accent: Theme.accent
    property color accent2: Theme.accentAlt
    // 0..1 – draws the mark in (welcome); 1 = static.
    property real progress: 1

    implicitWidth: root.vertical ? Math.max(mark.width, word.implicitWidth)
                                 : mark.width + (root.wordmark ? gap.width + word.implicitWidth : 0)
    implicitHeight: root.vertical ? mark.height + (root.wordmark ? root.size * 0.18 + word.implicitHeight : 0) : root.size

    Item { id: gap; width: root.size * 0.28 }

    Item {
        id: mark
        width: root.size
        height: root.size
        x: root.vertical ? (root.implicitWidth - width) / 2 : 0

        // Tile
        Rectangle {
            anchors.fill: parent
            radius: root.size * 0.3
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.95) }
                GradientStop { position: 1; color: Qt.rgba(root.accent2.r, root.accent2.g, root.accent2.b, 0.95) }
            }
            scale: 0.85 + 0.15 * root.progress
            opacity: Math.min(1, root.progress * 2)
        }
        // Island pill
        Rectangle {
            width: root.size * (0.32 + 0.3 * root.progress)
            height: root.size * 0.2
            radius: height / 2
            x: (parent.width - width) / 2
            y: root.size * 0.22
            color: "#0b0b10"
            Row {
                anchors.centerIn: parent
                spacing: root.size * 0.045
                opacity: Math.max(0, root.progress * 2 - 1)
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        width: index === 0 ? root.size * 0.11 : root.size * 0.05
                        height: root.size * 0.05
                        radius: height / 2
                        color: index === 0 ? root.accent : Qt.rgba(1, 1, 1, 0.55)
                    }
                }
            }
        }
        // Window silhouettes
        Rectangle {
            x: root.size * 0.18
            y: root.size * 0.5
            width: root.size * 0.36
            height: root.size * 0.3
            radius: root.size * 0.07
            color: Qt.rgba(1, 1, 1, 0.92)
            opacity: Math.max(0, root.progress * 2 - 0.6)
        }
        Rectangle {
            x: root.size * 0.58
            y: root.size * 0.5
            width: root.size * 0.24
            height: root.size * 0.3
            radius: root.size * 0.07
            color: Qt.rgba(1, 1, 1, 0.55)
            opacity: Math.max(0, root.progress * 2 - 0.8)
        }
    }

    Text {
        id: word
        visible: root.wordmark
        x: root.vertical ? (root.implicitWidth - implicitWidth) / 2 : mark.width + gap.width
        y: root.vertical ? mark.height + root.size * 0.18 : (root.size - implicitHeight) / 2
        text: Theme.shellName
        color: root.color
        font.family: Theme.font
        font.pixelSize: root.size * 0.52
        font.weight: Font.Bold
        font.letterSpacing: -0.03 * font.pixelSize
        opacity: Math.max(0, root.progress * 1.6 - 0.6)
    }
}
