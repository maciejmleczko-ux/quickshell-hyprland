import QtQuick
import "../../common"

// Segmented control Motywy | Tapety: equal-width segments, one indicator pill that slides
// between them with a spring (cross-fades with reduce motion).
Rectangle {
    id: segmented

    property int tab: 0
    property bool iconsOnly: false
    property var segmentsModel: [["󰏘", "Motywy"], ["󰸉", "Tapety"]]
    signal selected(int index)

    readonly property int segH: Theme.px(28)
    readonly property int inset: Theme.px(3)
    // Both segments as wide as the wider label.
    readonly property real widest: {
        let w = 0;
        for (let i = 0; i < segments.count; i++) {
            const it = segments.itemAt(i);
            if (it) w = Math.max(w, it.contentW);
        }
        return w;
    }
    readonly property int segW: Math.ceil(segmented.widest) + Theme.px(24)
    implicitWidth: segW * segmented.segmentsModel.length + inset * 2
    implicitHeight: segH + inset * 2
    radius: height / 2
    color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.7)

    // Sliding selection indicator (concentric: radius = outer − inset).
    Rectangle {
        x: segmented.inset + segmented.tab * segmented.segW
        y: segmented.inset
        width: segmented.segW
        height: segmented.segH
        radius: height / 2
        color: Theme.surfaceHi
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
    }

    Repeater {
        id: segments
        model: segmented.segmentsModel

        delegate: Item {
            id: segItem
            required property var modelData
            required property int index
            readonly property bool active: segmented.tab === segItem.index
            readonly property real contentW: segRow.implicitWidth
            x: segmented.inset + segItem.index * segmented.segW
            y: segmented.inset
            width: segmented.segW
            height: segmented.segH
            scale: segMouse.pressed ? Theme.pressScale : 1
            Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

            Row {
                id: segRow
                anchors.centerIn: parent
                spacing: Theme.px(6)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: segItem.modelData[0]
                    color: segItem.active ? Theme.accent : Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSize
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !segmented.iconsOnly
                    text: segItem.modelData[1]
                    color: segItem.active ? Theme.fg : Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                    font.weight: segItem.active ? Font.DemiBold : Font.Medium
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                }
            }

            MouseArea {
                id: segMouse
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: segmented.selected(segItem.index)
            }
        }
    }
}
