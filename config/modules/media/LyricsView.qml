import QtQuick
import Qt5Compat.GraphicalEffects
import "../../common"
import "../../services"

// "Tekst" tab: synced lyrics that scroll with the song (services/Lyrics.qml).
// The current line is large and in the accent colour, its neighbours fade with distance;
// the view glides to the current line with a spring. Scrolling by hand pauses following
// for a few seconds. Clicking a synced line seeks to it. Unsynced lyrics are shown as
// plain scrollable text.
Item {
    id: root

    readonly property var lines: Lyrics.lines
    readonly property int current: Lyrics.currentIndex
    readonly property bool synced: Lyrics.synced
    readonly property bool hasLines: Lyrics.status === "ready" && root.lines.length > 0

    // Paused auto-follow after the user scrolled.
    property bool userScrolled: false
    Timer { id: resume; interval: 3500; onTriggered: { root.userScrolled = false; root.follow() } }

    readonly property real lineSize: Theme.px(17)
    readonly property real currentScale: 1.18

    function follow(): void {
        if (!root.synced || root.userScrolled || !root.hasLines) return;
        const item = rep.itemAt(Math.max(0, root.current));
        if (!item) return;
        // Current line slightly above the middle (reads more naturally).
        const target = col.y + item.y + item.height / 2 - flick.height * 0.42;
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, target));
    }
    onCurrentChanged: { root.follow(); refollow.restart() }
    // Again once the previous line has shrunk back (its height animates).
    Timer { id: refollow; interval: 280; onTriggered: root.follow() }
    onLinesChanged: { flick.contentY = 0; Qt.callLater(root.follow) }
    onHeightChanged: Qt.callLater(root.follow)

    Flickable {
        id: flick
        anchors.fill: parent
        visible: root.hasLines
        clip: true
        contentWidth: width
        contentHeight: col.height + col.y * 2
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        // Edge fades through two offscreen layers – none in the low performance mode.
        layer.enabled: !Theme.reduceTransparency
        layer.effect: OpacityMask { maskSource: fadeMask }

        // Glide to the current line; never fight the user's own scrolling.
        Behavior on contentY {
            enabled: !Theme.reduceMotion && !flick.moving && !flick.dragging && !root.userScrolled
            SpringAnimation { spring: 3.2; damping: 0.42; epsilon: 0.4 }
        }
        onMovementStarted: { root.userScrolled = true; resume.restart() }
        onMovementEnded: resume.restart()

        Column {
            id: col
            // Padding so the first / last line can reach the reading position.
            y: root.synced ? Math.round(flick.height * 0.36) : Theme.px(6)
            width: flick.width
            spacing: Theme.px(10)

            Repeater {
                id: rep
                model: root.lines

                Item {
                    id: line
                    required property var modelData
                    required property int index
                    readonly property int dist: root.synced && root.current >= 0 ? Math.abs(index - root.current) : (root.synced ? 2 : 0)
                    readonly property bool isCurrent: root.synced && index === root.current

                    width: col.width
                    height: label.height * (line.isCurrent ? root.currentScale : 1)
                    Behavior on height { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.1 } }

                    Text {
                        id: label
                        // Scaled from the left edge; narrower so the scaled line still fits.
                        width: Math.floor(parent.width / root.currentScale)
                        transformOrigin: Item.TopLeft
                        scale: line.isCurrent ? root.currentScale : 1
                        Behavior on scale { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.002 } }
                        text: line.modelData.text !== "" ? line.modelData.text : (root.synced ? "♪" : " ")
                        wrapMode: Text.WordWrap
                        color: line.isCurrent ? Theme.accent : Theme.fg
                        Behavior on color { ColorAnimation { duration: Theme.animMs } }
                        opacity: !root.synced ? 0.85
                            : line.isCurrent ? 1
                            : line.dist === 1 ? 0.55
                            : line.dist === 2 ? 0.34 : 0.2
                        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        font.family: Theme.font
                        font.pixelSize: root.synced ? root.lineSize : Theme.fontSize + Theme.fontPx(1)
                        font.weight: line.isCurrent ? Font.Bold : Font.DemiBold
                        font.letterSpacing: Theme.tracking(root.synced ? root.lineSize : Theme.fontSize + Theme.px(1))
                        lineHeight: 1.08
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.synced && Media.canSeek
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            root.userScrolled = false;
                            Media.setPosition(line.modelData.t + Lyrics.offset + 0.05);
                        }
                    }
                }
            }
        }
    }

    // Edge fades (top / bottom): the text fades out instead of being cut off.
    Item {
        id: fadeMask
        anchors.fill: flick
        visible: false
        layer.enabled: flick.layer.enabled
        readonly property real edge: Math.min(0.2, Theme.px(28) / Math.max(1, height))
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: flick.contentY > 1 ? "transparent" : "black" }
                GradientStop { position: fadeMask.edge; color: "black" }
                GradientStop { position: 1 - fadeMask.edge; color: "black" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }

    // Status / empty states
    Column {
        anchors.centerIn: parent
        width: parent.width - Theme.px(24)
        visible: !root.hasLines
        spacing: Theme.px(6)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Lyrics.status === "loading" ? "󰑓" : Lyrics.status === "instrumental" ? "󰝚" : "󰗃"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontPx(28)
            RotationAnimator on rotation {
                running: Lyrics.status === "loading" && !Theme.reduceMotion
                from: 0; to: 360; duration: 1100; loops: Animation.Infinite
            }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: ({
                loading: "Szukam tekstu…",
                notFound: "Nie znaleziono tekstu",
                instrumental: "Utwór instrumentalny",
                disabled: "Pobieranie tekstów jest wyłączone",
                error: "Nie udało się pobrać tekstu",
                idle: Media.hasPlayer ? "Brak tekstu" : "Nic nie gra"
            })[Lyrics.status] ?? ""
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.weight: Font.Medium
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: text !== ""
            text: ({
                notFound: "Wybierz plik .lrc albo zapisz go jako ~/Music/Lyrics/„Wykonawca - Tytuł.lrc”",
                disabled: "Lokalne pliki .lrc nadal działają. Włącz LRCLIB: lyricsEnabled w settings.json",
                error: "Sprawdź połączenie z lrclib.net – spróbuj ponownie klawiszem R"
            })[Lyrics.status] ?? ""
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
