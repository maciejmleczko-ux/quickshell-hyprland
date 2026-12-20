import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../common"
import "../../services"

// Compact grid of colour themes (same cards as the "Wygląd" panel, SUPER + T, smaller):
// "Z tapety" first, then the presets. Each card: the theme's wallpaper with a mini window
// in its colours, name and palette swatches. Click = apply (with its wallpaper),
// Shift + click = colours only.
Item {
    id: root

    readonly property var model: [{ auto: true, id: "wallpaper", name: "Z tapety" }].concat(ThemeService.themes)
    readonly property int columns: Math.max(2, Math.floor((root.width + root.spacing) / (Theme.px(130) + root.spacing)))
    readonly property real spacing: Theme.px(12)
    readonly property real cardW: Math.floor((root.width - root.spacing * (root.columns - 1)) / root.columns)
    readonly property real thumbH: Math.round(root.cardW * 10 / 16)
    readonly property int thumbRadius: Theme.concentric(Theme.radius, Theme.px(6))

    implicitHeight: grid.implicitHeight

    function wallpaperOf(t: var): string {
        return t.auto ? Wallpaper.current : ThemeService.wallpaperFor(t);
    }

    Grid {
        id: grid
        width: root.width
        columns: root.columns
        columnSpacing: root.spacing
        rowSpacing: root.spacing

        Repeater {
            model: root.model

            delegate: Item {
                id: card
                required property var modelData
                readonly property bool isAuto: card.modelData.auto === true
                readonly property bool isActive: card.isAuto
                    ? ThemeService.mode === "wallpaper"
                    : ThemeService.mode === "preset" && ThemeService.current === card.modelData.id
                readonly property var pal: card.isAuto ? ThemeService.wallpaperPalette : card.modelData.colors
                width: root.cardW
                height: root.thumbH + Theme.px(30)

                Item {
                    id: thumbBox
                    width: parent.width
                    height: root.thumbH
                    scale: cardMouse.pressed ? Theme.pressScale : (cardMouse.containsMouse ? 1.025 : 1)
                    Behavior on scale { NumberAnimation { duration: Theme.pressMs * 1.5; easing.type: Easing.OutQuad } }

                    // Active ring: 2 px accent, 2 px gap, outside the thumbnail.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -Theme.px(4)
                        radius: root.thumbRadius + Theme.px(4)
                        color: "transparent"
                        border.width: Theme.px(2)
                        border.color: Theme.accent
                        opacity: card.isActive ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                    }

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: root.thumbRadius
                        color: card.pal && card.pal.bg ? card.pal.bg : Theme.bgAlt
                        border.width: 1
                        border.color: Theme.glassEdge

                        Image {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            sourceSize: Qt.size(320, 200)
                            source: Wallpaper.toUrl(root.wallpaperOf(card.modelData))
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                        }

                        // Mini window in the theme's colours
                        Rectangle {
                            visible: !!card.pal
                            anchors { left: parent.left; bottom: parent.bottom; margins: Theme.px(8) }
                            width: parent.width * 0.52
                            height: parent.height * 0.42
                            radius: Theme.px(5)
                            color: card.pal ? card.pal.bg : "transparent"
                            border.width: 1
                            border.color: card.pal ? card.pal.accent : "transparent"
                            Column {
                                anchors { fill: parent; margins: Theme.px(6) }
                                spacing: Theme.px(4)
                                Rectangle { width: parent.width * 0.7; height: Theme.px(4); radius: height / 2; color: card.pal ? card.pal.fg : "transparent" }
                                Rectangle { width: parent.width * 0.45; height: Theme.px(4); radius: height / 2; color: card.pal ? card.pal.fgDim : "transparent" }
                                Rectangle { width: parent.width * 0.42; height: Theme.px(9); radius: Theme.px(3); color: card.pal ? card.pal.accent : "transparent" }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: card.isAuto && !card.pal
                            text: String.fromCodePoint(0xF0E09) + "  …"
                            color: Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                        }

                        // Badge on the active theme
                        Rectangle {
                            visible: card.isActive
                            anchors { top: parent.top; right: parent.right; margins: Theme.px(5) }
                            width: Theme.px(18); height: width; radius: width / 2
                            color: Theme.accent
                            Glyph {
                                anchors.centerIn: parent
                                code: 0xF012C // check
                                size: Theme.fontSizeSmall
                                color: Theme.bg
                            }
                        }
                    }
                }

                RowLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Theme.px(22)
                    spacing: Theme.px(6)

                    Text {
                        Layout.fillWidth: true
                        text: card.modelData.name
                        color: card.isActive ? Theme.accent : Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        font.weight: card.isActive ? Font.DemiBold : Font.Medium
                        elide: Text.ElideRight
                    }
                    Row {
                        spacing: -Theme.px(3)
                        Repeater {
                            model: ["bg", "fg", "accent", "accentAlt"]
                            delegate: Rectangle {
                                id: swatch
                                required property string modelData
                                width: Theme.px(12); height: width; radius: width / 2
                                color: card.pal && card.pal[swatch.modelData] ? card.pal[swatch.modelData] : Theme.surface
                                border.width: 1
                                border.color: Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.9)
                            }
                        }
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (card.isAuto) ThemeService.fromWallpaper();
                        else ThemeService.apply(card.modelData.id, (mouse.modifiers & Qt.ShiftModifier) === 0);
                    }
                }
            }
        }
    }
}
