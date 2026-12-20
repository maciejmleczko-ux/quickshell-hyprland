import QtQuick
import QtQuick.Layouts
import "../../common"

// Fake kitty window for the Terminal settings: terminal palette (services/terminal.js
// ansiPalette), font, background opacity, padding, tab bar style, cursor, and the prompt
// preview lines (rich text) followed by a coloured `ls`.
Item {
    id: root

    property var palette: null
    property string promptHtml: ""
    property string promptHtmlError: ""
    property string fontFamily: Theme.fontMono
    property real fontSize: 11
    property real bgOpacity: 1
    property int padding: 8
    property string tabBar: "powerline"
    property string cursor: "beam"
    property bool cursorBlink: true

    readonly property var p: root.palette ?? { bg: "#1e1e2e", fg: "#cdd6f4", cursor: "#89b4fa", ansi: [],
        tabActiveBg: "#89b4fa", tabActiveFg: "#1e1e2e", tabInactiveBg: "#313244", tabInactiveFg: "#a6adc8", tabBarBg: "#181825" }
    function ansi(i: int): color { return root.p.ansi && root.p.ansi[i] ? root.p.ansi[i] : root.p.fg }
    readonly property real fs: Theme.fontPx(root.fontSize * 1.1)

    implicitHeight: Theme.px(236)

    // Backdrop (stands in for the wallpaper behind a translucent terminal).
    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        clip: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Theme.accentAlt }
        }
        Rectangle { x: parent.width * 0.7; y: parent.height * 0.45; width: parent.height * 0.7; height: width; radius: width / 2; color: Theme.good; opacity: 0.7 }
    }

    Rectangle {
        id: win
        anchors.fill: parent
        anchors.margins: Theme.px(14)
        radius: Theme.radiusSmall + Theme.px(2)
        color: Qt.rgba(Qt.color(root.p.bg).r, Qt.color(root.p.bg).g, Qt.color(root.p.bg).b, root.bgOpacity)
        border.width: Theme.px(2)
        border.color: root.p.borderActive ?? Theme.accent
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.px(2)
            spacing: 0

            // Tab bar
            Rectangle {
                visible: root.tabBar !== "hidden"
                Layout.fillWidth: true
                implicitHeight: Math.round(root.fs * 1.7)
                color: root.p.tabBarBg
                radius: win.radius - Theme.px(2)
                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.tabBar === "separator" ? Theme.px(10) : 0
                    Repeater {
                        model: ["1 zsh", "2 nvim", "3 htop"]
                        delegate: Row {
                            id: tab
                            required property string modelData
                            required property int index
                            readonly property bool active: tab.index === 0
                            Rectangle {
                                width: tabText.implicitWidth + Theme.px(16)
                                height: Math.round(root.fs * 1.7)
                                color: root.tabBar === "separator" ? "transparent" : (tab.active ? root.p.tabActiveBg : root.p.tabInactiveBg)
                                Text {
                                    id: tabText
                                    anchors.centerIn: parent
                                    text: tab.modelData
                                    color: root.tabBar === "separator" ? (tab.active ? root.p.tabActiveBg : root.p.tabInactiveFg)
                                         : (tab.active ? root.p.tabActiveFg : root.p.tabInactiveFg)
                                    font.family: root.fontFamily
                                    font.pixelSize: root.fs * 0.9
                                    font.bold: tab.active
                                }
                            }
                            Text {
                                visible: root.tabBar !== "separator"
                                text: root.tabBar === "slant" ? "\ue0bc" : "\ue0b0"
                                color: tab.active ? root.p.tabActiveBg : root.p.tabInactiveBg
                                font.family: Theme.fontMono
                                font.pixelSize: Math.round(root.fs * 1.7)
                                height: Math.round(root.fs * 1.7)
                                verticalAlignment: Text.AlignVCenter
                            }
                            Text {
                                visible: root.tabBar === "separator" && tab.index < 2
                                text: "┇"
                                color: root.p.tabInactiveFg
                                font.family: root.fontFamily
                                font.pixelSize: root.fs * 0.9
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }

            Column {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: Theme.px(root.padding * 0.8) + Theme.px(4)
                spacing: Theme.px(2)
                clip: true

                // Previous command: failed (red symbol), then `ls` output, then the live prompt.
                Text {
                    textFormat: Text.RichText
                    text: root.promptHtmlError + "<span style=\"color:" + root.p.fg + "\">cat todo.md</span>"
                    font.family: root.fontFamily
                    font.pixelSize: root.fs
                }
                Text {
                    text: "cat: todo.md: Nie ma takiego pliku ani katalogu"
                    color: root.p.fg
                    font.family: root.fontFamily
                    font.pixelSize: root.fs
                }
                Text {
                    textFormat: Text.RichText
                    text: root.promptHtml + "<span style=\"color:" + root.p.fg + "\">ls</span>"
                    font.family: root.fontFamily
                    font.pixelSize: root.fs
                }
                Row {
                    spacing: root.fs * 1.2
                    Repeater {
                        model: [["Dokumenty/", 4], ["obrazy/", 4], ["build.sh", 2], ["README.md", 7], ["notatki.txt", 7], ["archiwum.tar", 1], ["link", 6]]
                        delegate: Text {
                            required property var modelData
                            text: modelData[0]
                            color: root.ansi(modelData[1])
                            font.family: root.fontFamily
                            font.pixelSize: root.fs
                            font.bold: modelData[1] === 4
                        }
                    }
                }
                Row {
                    Text {
                        textFormat: Text.RichText
                        text: root.promptHtml
                        font.family: root.fontFamily
                        font.pixelSize: root.fs
                    }
                    Rectangle {
                        id: caret
                        width: root.cursor === "block" ? root.fs * 0.6 : root.cursor === "beam" ? Math.max(2, Theme.px(2)) : root.fs * 0.6
                        height: root.cursor === "underline" ? Math.max(2, Theme.px(2)) : root.fs * 1.2
                        y: root.cursor === "underline" ? root.fs * 1.15 : 0
                        color: root.p.cursor
                        SequentialAnimation on opacity {
                            running: root.cursorBlink && !Theme.reduceMotion
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) caret.opacity = 1
                            NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutQuad }
                            NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }

            // Palette strip (the 16 ANSI colours)
            Row {
                Layout.alignment: Qt.AlignRight
                Layout.margins: Theme.px(8)
                spacing: Theme.px(3)
                Repeater {
                    model: 16
                    delegate: Rectangle {
                        required property int index
                        width: Theme.px(12); height: Theme.px(12); radius: Theme.px(3)
                        color: root.ansi(index)
                    }
                }
            }
        }
    }
}
