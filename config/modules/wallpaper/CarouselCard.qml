import QtQuick
import Quickshell.Widgets
import "../../common"
import "../../services"
import "carousel.js" as CM

// One tall, sheared card of the wallpaper carousel (WallpaperCarousel.qml sets geometry).
// The whole card – frame, image and badges – is sheared by `skew` around its centre with
// a Matrix4x4, so all cards are parallelograms with parallel edges; the image is not
// counter-sheared (it leans with the card, like a printed slat).
//
// Side cards (t ≥ 1) are dimmed; the focused card (t → 0) gets a sharper, screen-sized
// decode on top of the shared thumbnail (Theme.thumbHeight: 512 px, 360 px in the low
// performance mode) once the deck has come to rest.
// Dimming, the shadow's depth and the parallax of the picture follow t / offset
// continuously (carousel.js dimAt / liftAt / parallaxAt), so they track the deck's motion
// exactly; only hover and press have their own short animations. The carousel sets the
// card's scale through `baseScale` (lift, entrance); press feedback multiplies on top.
Item {
    id: card

    property string path: ""
    property real t: 0                // distance from the centre, in cards
    property real offset: 0           // signed distance (i − position), drives the parallax
    property real baseScale: 1        // set by the carousel (lift of the focused card, entrance)
    property real skew: 0             // tan(angle), 0 = upright
    property bool settled: true       // carousel at rest (no drag / spring)
    property bool isCurrent: false    // this is the wallpaper on the desktop
    property bool hovered: false
    property bool pressed: false
    property real dpr: 1
    property real fullHeight: 512     // height of the focused card (decode size of the sharp image)
    property int radius: Theme.radius

    readonly property bool focused: card.t < 0.5
    // Latched: stays loaded while the card keeps focus, even if the deck moves a little.
    property bool hiResWanted: false
    onSettledChanged: if (card.settled && card.focused) card.hiResWanted = true
    onFocusedChanged: card.hiResWanted = card.focused && card.settled
    Component.onCompleted: card.hiResWanted = card.focused && card.settled

    transform: Matrix4x4 {
        matrix: Qt.matrix4x4(1, card.skew, 0, -card.skew * card.height / 2,
                             0, 1, 0, 0,
                             0, 0, 1, 0,
                             0, 0, 0, 1)
    }

    property real pressK: card.pressed ? Theme.pressScale : 1
    Behavior on pressK { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
    scale: card.baseScale * card.pressK

    // 0 … 1: how far the card is lifted toward the viewer (1 = focused, at rest in the centre).
    readonly property real lift: Theme.reduceMotion ? 0 : (CM.liftAt(card.t) - 1) / CM.LIFT
    // Parallax: the picture is drawn `pad` wider on each side and slides against the motion.
    readonly property real pad: Theme.reduceMotion ? 0 : Math.round(card.width * 0.05)
    readonly property real imageX: -card.pad * (1 + CM.parallaxAt(card.offset))

    Loader {
        anchors.fill: parent
        active: card.t < 2.5 && !Theme.reduceTransparency
        source: Qt.resolvedUrl("CardShadow.qml")
        opacity: Math.max(0, 1 - card.t * 0.45)
        onLoaded: {
            item.radius = Qt.binding(() => card.radius);
            // Deeper, softer shadow under the lifted card.
            item.offset.y = Qt.binding(() => 14 + 10 * card.lift);
            item.blur = Qt.binding(() => 28 + 14 * card.lift);
        }
        z: -1
    }

    ClippingRectangle {
        id: frame
        anchors.fill: parent
        radius: card.radius
        color: Theme.bgAlt

        Image {
            id: thumb
            x: card.imageX
            width: frame.width + card.pad * 2
            height: frame.height
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            // Only the height: the whole image is decoded (Theme.thumbHeight px tall) so the same
            // cached thumbnail serves a narrow side slat and the wide centre card.
            sourceSize.height: Theme.thumbHeight
            source: Wallpaper.toUrl(card.path)
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        }

        // Sharp decode for the focused card, loaded once the deck rests.
        Loader {
            id: hiRes
            x: card.imageX
            width: frame.width + card.pad * 2
            height: frame.height
            active: card.hiResWanted && card.path !== ""
            sourceComponent: Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                smooth: true
                sourceSize.height: Math.min(2160, Math.ceil(card.fullHeight * card.dpr))
                source: Wallpaper.toUrl(card.path)
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.animMs * 1.5 } }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: thumb.status !== Image.Ready
            text: thumb.status === Image.Error ? "󰋩" : "…"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeLarge
        }

        // Dim the side cards: the deck reads as depth, the centre card as the subject.
        property real hoverK: card.hovered ? 0.45 : 1
        Behavior on hoverK { NumberAnimation { duration: Theme.animMs } }
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: CM.dimAt(card.t) * frame.hoverK
        }

        // Bottom gradient under the caption of the focused card.
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: parent.height * 0.32
            opacity: Math.max(0, 1 - card.t * 2)
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.55) }
            }
        }

        // Badge: this wallpaper is on the desktop.
        Rectangle {
            visible: card.isCurrent
            anchors { top: parent.top; left: parent.left; margins: Theme.px(12) }
            width: Theme.px(24); height: width; radius: width / 2
            color: Theme.accent
            Text {
                anchors.centerIn: parent
                text: "󰄬"
                color: Theme.bg
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
            }
        }

        // File name on the focused card (monospace, like a slide label).
        Text {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            anchors.margins: Theme.px(16)
            opacity: Math.max(0, 1 - card.t * 2.5)
            text: Wallpaper.fileName(card.path)
            color: "white"
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
            font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
            elide: Text.ElideMiddle
        }
    }

    // Edge: a thin light line around the focused card, a dark one around the others.
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"
        border.width: card.focused ? 1.5 : 1
        border.color: card.focused ? Qt.rgba(1, 1, 1, 0.35)
                    : card.hovered ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(0, 0, 0, 0.35)
    }
}
