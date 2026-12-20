import QtQuick
import "../../common"
import "../settings" as S
import "desktop.js" as D

// Bottom sheet of the desktop editor: every widget type, grouped (Zegary / System / Audio /
// Inne), each card with a live miniature of the widget. Click a card to add the widget at a
// free spot, or drag it onto the desktop (dragStarted / dragMoved / dragEnded carry the
// pointer in `space` coordinates; the editor draws the ghost and drops it).
GlassPanel {
    id: sheet

    property Item space: null              // coordinate space for drag positions
    property int groupIndex: 0
    property bool collapsed: false
    signal addRequested(string type)
    signal dragStarted(string type, real x, real y)
    signal dragMoved(real x, real y)
    signal dragEnded(real x, real y)

    readonly property var group: D.GROUPS[sheet.groupIndex]
    readonly property var types: D.typesIn(sheet.group.id)
    readonly property real cardW: Theme.px(184)
    readonly property real thumbH: Theme.px(118)
    readonly property real headerH: Theme.px(52)
    readonly property real fullH: sheet.headerH + sheet.thumbH + Theme.px(66)

    radius: Theme.radiusLarge
    height: sheet.collapsed ? sheet.headerH : sheet.fullH
    Behavior on height { enabled: !Theme.reduceMotion; PanelSpring {} }
    clip: false

    // Swallow clicks (no deselect / pass-through to the desktop below).
    MouseArea { anchors.fill: parent }

    // ── Header ──
    Item {
        id: header
        width: parent.width
        height: sheet.headerH

        Row {
            x: Theme.px(18)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.px(10)
            Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF1355; size: Theme.fontSizeLarge + Theme.fontPx(2); color: Theme.accent }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Dodaj widżet"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !sheet.collapsed && sheet.width > Theme.px(860)
                text: "kliknij albo przeciągnij na pulpit"
                color: Theme.fgDim
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }
        }
        S.SegmentedControl {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: sheet.width > Theme.px(860) ? Theme.px(60) : Theme.px(20)
            model: D.GROUPS.map(g => g.name)
            currentIndex: sheet.groupIndex
            onSelected: i => { sheet.groupIndex = i; sheet.collapsed = false; list.positionViewAtBeginning(); }
        }
        ActionButton {
            anchors.right: parent.right
            anchors.rightMargin: Theme.px(12)
            anchors.verticalCenter: parent.verticalCenter
            size: Theme.px(32)
            variant: "ghost"
            code: sheet.collapsed ? 0xF0143 : 0xF0140
            tip: sheet.collapsed ? "Pokaż galerię" : "Zwiń galerię"
            onClicked: sheet.collapsed = !sheet.collapsed
        }
    }

    // ── Cards ──
    ListView {
        id: list
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.px(14)
        anchors.rightMargin: Theme.px(14)
        anchors.bottomMargin: Theme.px(12)
        orientation: ListView.Horizontal
        spacing: Theme.px(12)
        clip: true
        visible: opacity > 0
        opacity: sheet.collapsed ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        boundsBehavior: Flickable.StopAtBounds
        model: sheet.types
        // Fresh cards fade in when the group changes.
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.fadeInMs } }
        // Cards take the drag (preventStealing): the wheel scrolls the row instead.
        WheelHandler {
            onWheel: event => {
                const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                list.contentX = Math.max(0, Math.min(list.contentWidth - list.width, list.contentX - d));
            }
        }

        delegate: Item {
            id: card
            required property var modelData
            required property int index
            width: sheet.cardW
            height: list.height

            readonly property bool hot: cardMouse.containsMouse && !cardMouse.dragging
            Rectangle {
                id: thumb
                width: parent.width
                height: sheet.thumbH
                radius: Theme.radius
                color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, card.hot ? 0.09 : (Theme.dark ? 0.05 : 0.04))
                border.width: 1
                border.color: card.hot ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.55) : Theme.glassEdge
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                clip: true
                scale: cardMouse.pressed ? Theme.pressScale : (card.hot && !Theme.reduceMotion ? 1.03 : 1)
                Behavior on scale { NumberAnimation { duration: Theme.pressMs * 1.5; easing.type: Easing.OutQuad } }

                // Live miniature, fitted into the thumbnail.
                Loader {
                    id: mini
                    readonly property real fit: Math.min((thumb.width - Theme.px(20)) / card.modelData.w,
                                                         (thumb.height - Theme.px(20)) / card.modelData.h)
                    anchors.centerIn: parent
                    width: item ? item.implicitWidth : 0
                    height: item ? item.implicitHeight : 0
                    source: Qt.resolvedUrl("widgets/" + card.modelData.file)
                    onLoaded: {
                        item.preview = true;
                        item.live = true;
                        item.options = JSON.parse(JSON.stringify(card.modelData.options));
                        item.sc = Qt.binding(() => mini.fit);
                        item.areaWidth = card.modelData.w * mini.fit;
                    }
                }
                // "+" badge on hover
                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.px(8)
                    width: Theme.px(24)
                    height: width
                    radius: width / 2
                    color: Theme.accent
                    opacity: card.hot ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                    Glyph { anchors.centerIn: parent; code: 0xF0415; size: Theme.px(15); color: Theme.bg }
                }
            }
            Row {
                anchors.top: thumb.bottom
                anchors.topMargin: Theme.px(9)
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.px(6)
                Glyph { anchors.verticalCenter: parent.verticalCenter; code: card.modelData.icon; size: Theme.fontSize; color: Theme.fgDim }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.modelData.name
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, sheet.cardW - Theme.px(26))
                }
            }

            MouseArea {
                id: cardMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                preventStealing: true
                property bool dragging: false
                property bool wasDrag: false
                property point start
                onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); dragging = false; wasDrag = false; }
                onPositionChanged: mouse => {
                    if (!pressed || !sheet.space) return;
                    const p = mapToItem(sheet.space, mouse.x, mouse.y);
                    if (!dragging && Math.hypot(mouse.x - start.x, mouse.y - start.y) > Theme.px(8)) {
                        dragging = true;
                        sheet.dragStarted(card.modelData.type, p.x, p.y);
                    } else if (dragging) {
                        sheet.dragMoved(p.x, p.y);
                    }
                }
                onReleased: mouse => {
                    if (dragging && sheet.space) {
                        const p = mapToItem(sheet.space, mouse.x, mouse.y);
                        sheet.dragEnded(p.x, p.y);
                        wasDrag = true;
                    }
                    dragging = false;
                }
                onCanceled: {
                    if (dragging) sheet.dragEnded(NaN, NaN);
                    dragging = false;
                }
                onClicked: if (!wasDrag) sheet.addRequested(card.modelData.type)
            }
        }
    }
}
