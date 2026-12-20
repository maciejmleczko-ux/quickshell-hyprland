import QtQuick
import Quickshell
import "../../common"
import "../../services"
import "desktop.js" as D

// One placed desktop widget: loads widgets/<file> for its type and, in the editor, adds
// the chrome around it – outline on hover, drag to move (soft grid + alignment guides,
// WidgetLayer.snapMove), × to remove, gear for options, corner handle to scale. Changes are
// written to Settings.desktopWidgets when a gesture ends.
Item {
    id: frame

    required property string wid
    required property Item host

    readonly property var w: frame.host.byId[frame.wid] ?? null
    readonly property var info: frame.w ? D.typeInfo(frame.w.type) : null
    readonly property bool editing: frame.host.editing
    readonly property Item content: loader.item

    // Scale while the corner handle is dragged (else the stored one).
    property real dragScale: -1
    readonly property real widgetScale: frame.dragScale > 0 ? frame.dragScale : (frame.w?.scale ?? 1)
    readonly property real sc: Theme.uiScale * frame.host.screenSc * frame.widgetScale

    // Position while dragging (else bound to the stored fractions).
    property bool moving: false
    property real moveX: 0
    property real moveY: 0
    property bool removing: false

    // Input region of this widget (DesktopWidgets' window mask).
    readonly property Region region: Region { item: frame }

    readonly property bool hovered: hover.hovered || moveDrag.active || scaleDrag.active
    readonly property bool hiddenHere: (frame.content?.hidden ?? false) && !frame.editing

    width: Math.ceil(frame.content?.implicitWidth ?? 100)
    height: Math.ceil(frame.content?.implicitHeight ?? 100)
    x: frame.moving ? frame.moveX : frame.host.fracToX(frame.w?.x ?? 0.5, frame.width)
    y: frame.moving ? frame.moveY : frame.host.fracToY(frame.w?.y ?? 0.5, frame.height)
    z: frame.moving || scaleDrag.active ? 10 : (frame.host.selectedId === frame.wid ? 5 : 0)
    visible: !frame.hiddenHere && frame.info !== null

    function accentFor(v: var): color {
        switch (v) {
        case "alt": return Theme.accentAlt;
        case "good": return Theme.good;
        case "warn": return Theme.warn;
        case "bad": return Theme.bad;
        case "fg": return Theme.fg;
        case "accent": case "auto": case undefined: case null: case "": return Theme.accent;
        default: return /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(String(v)) ? String(v) : Theme.accent;
        }
    }

    // ── Appear / remove ─────────────────────────────────────
    property real presence: 0
    Component.onCompleted: frame.presence = 1
    Behavior on presence { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.002 } }
    opacity: Math.min(1, frame.presence) * (frame.removing ? 0 : 1) * ((frame.content?.hidden ?? false) ? 0.45 : 1)
    Behavior on opacity { NumberAnimation { duration: Theme.fadeOutMs } }
    scale: (Theme.reduceMotion ? 1 : 0.9 + 0.1 * frame.presence) * (frame.removing && !Theme.reduceMotion ? 0.85 : 1)
         * (frame.moving && !Theme.reduceMotion ? 1.02 : 1)
    Behavior on scale { enabled: !Theme.reduceMotion && frame.presence >= 1; PanelSpring { epsilon: 0.002 } }
    Timer {
        interval: Theme.exitMs
        running: frame.removing
        onTriggered: frame.host.removeWidget(frame.wid)
    }

    Loader {
        id: loader
        source: frame.info ? Qt.resolvedUrl("widgets/" + frame.info.file) : ""
        asynchronous: false
        onLoaded: {
            item.sc = Qt.binding(() => frame.sc);
            item.options = Qt.binding(() => frame.w?.options ?? {});
            item.live = Qt.binding(() => frame.host.live || frame.editing);
            item.editing = Qt.binding(() => frame.editing);
            item.areaWidth = Qt.binding(() => frame.host.width);
            item.accentColor = Qt.binding(() => frame.accentFor(frame.w?.options?.accent));
        }
    }

    // ── Editor chrome ───────────────────────────────────────
    HoverHandler {
        id: hover
        enabled: frame.editing
        cursorShape: moveDrag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    }
    // Swallows clicks in the editor, so widget controls don't react while arranging.
    MouseArea {
        anchors.fill: parent
        enabled: frame.editing
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) frame.host.optionsRequested(frame, frame.wid);
            else frame.host.selectedId = "";
        }
        onDoubleClicked: frame.host.optionsRequested(frame, frame.wid)
    }
    DragHandler {
        id: moveDrag
        enabled: frame.editing && !frame.removing
        target: null
        dragThreshold: 4
        property real startX: 0
        property real startY: 0
        onActiveChanged: {
            if (active) {
                startX = frame.x;
                startY = frame.y;
                frame.moveX = frame.x;
                frame.moveY = frame.y;
                frame.moving = true;
                frame.host.selectedId = "";
            } else {
                frame.host.clearGuides();
                frame.host.save(frame.wid, { x: frame.host.xToFrac(frame.moveX), y: frame.host.yToFrac(frame.moveY) });
                frame.moving = false;
            }
        }
        onActiveTranslationChanged: if (active) {
            const p = frame.host.snapMove(frame, startX + activeTranslation.x, startY + activeTranslation.y);
            frame.moveX = p.x;
            frame.moveY = p.y;
        }
    }

    readonly property real chromeR: Math.round(22 * frame.sc) + Theme.px(6)
    Rectangle {
        anchors.fill: parent
        anchors.margins: -Theme.px(6)
        radius: frame.chromeR
        visible: frame.editing
        color: frame.hovered ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.08) : "transparent"
        border.width: frame.hovered ? 2 : 1
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b,
                              frame.moving ? 0.95 : frame.hovered ? 0.75 : 0.32)
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
        Behavior on border.color { ColorAnimation { duration: Theme.animMs } }
    }

    // Name + scale label above the widget.
    Rectangle {
        visible: opacity > 0
        opacity: frame.editing && (frame.hovered || frame.host.selectedId === frame.wid) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: -height - Theme.px(14)
        width: label.implicitWidth + Theme.px(18)
        height: label.implicitHeight + Theme.px(8)
        radius: height / 2
        color: Theme.surfaceHi
        Text {
            id: label
            anchors.centerIn: parent
            text: (frame.info?.name ?? "") + (scaleDrag.active || Math.abs(frame.widgetScale - 1) > 0.001
                  ? "  ·  " + Math.round(frame.widgetScale * 100) + "%" : "")
                  + ((frame.content?.hidden ?? false) ? "  ·  ukryty – brak danych" : "")
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
        }
    }

    component ChromeButton: Rectangle {
        id: cb
        property int code: 0
        property color tint: Theme.surfaceHi
        property color glyphColor: Theme.fg
        signal clicked()
        width: Theme.px(28)
        height: width
        radius: width / 2
        color: cbMouse.containsMouse ? Qt.lighter(cb.tint, 1.15) : cb.tint
        border.width: 1
        border.color: Theme.glassEdge
        visible: opacity > 0
        opacity: frame.editing && frame.hovered && !frame.moving ? 1 : 0
        scale: (cbMouse.pressed ? Theme.pressScale : 1) * (Theme.reduceMotion ? 1 : 0.7 + 0.3 * opacity)
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        Glyph { anchors.centerIn: parent; code: cb.code; size: Theme.px(15); color: cb.glyphColor }
        MouseArea {
            id: cbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: cb.clicked()
        }
    }

    ChromeButton {
        x: -Theme.px(14)
        y: -Theme.px(14)
        code: 0xF0156 // close
        tint: Theme.bad
        glyphColor: Theme.bg
        onClicked: frame.removing = true
    }
    ChromeButton {
        x: frame.width - width + Theme.px(14)
        y: -Theme.px(14)
        visible: opacity > 0 && ((frame.info?.schema?.length ?? 0) > 0 || frame.host.multiScreen)
        code: 0xF08BB // cog-outline
        onClicked: frame.host.optionsRequested(frame, frame.wid)
    }

    // Scale handle (bottom-right corner).
    Rectangle {
        id: handle
        x: frame.width - width / 2 + Theme.px(4)
        y: frame.height - height / 2 + Theme.px(4)
        width: Theme.px(22)
        height: width
        radius: width / 2
        color: Theme.accent
        border.width: Theme.px(3)
        border.color: Theme.bg
        visible: opacity > 0
        opacity: frame.editing && (frame.hovered || scaleDrag.active) && !frame.moving ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        Glyph { anchors.centerIn: parent; code: 0xF045D; size: Theme.px(11); color: Theme.bg }
        HoverHandler { cursorShape: Qt.SizeFDiagCursor }
        DragHandler {
            id: scaleDrag
            target: null
            enabled: frame.editing
            dragThreshold: 2
            property real startScale: 1
            property real startDiag: 1
            onActiveChanged: {
                if (active) {
                    startScale = frame.widgetScale;
                    startDiag = Math.max(40, Math.hypot(frame.width, frame.height));
                    frame.dragScale = startScale;
                } else {
                    frame.host.save(frame.wid, { scale: Math.round(frame.dragScale * 100) / 100 });
                    frame.dragScale = -1;
                }
            }
            onActiveTranslationChanged: if (active) {
                const d = (activeTranslation.x + activeTranslation.y) / Math.SQRT2;
                const s = startScale * (startDiag + d) / startDiag;
                frame.dragScale = Math.max(0.5, Math.min(2.5, Math.round(s * 20) / 20));
            }
        }
    }
}
