import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../../common"
import "../../services"

// Stacked notification popups in the top-right corner (glass cards).
// The daemon itself lives in services/Notifs.qml.
//
// Motion: a new card slides in from the right edge of the screen, a closed one slides back
// out to the right; the cards around it move to their new place with a spring.
// Because a Notification object is destroyed when it closes, the cards are kept in a local
// ListModel (`cards`) synced with Notifs.popups, and every card keeps the last values it
// showed so it can still be drawn while it slides out.
Scope {
    id: root

    // Preferred card width; never wider than the screen minus 12 px on each side.
    readonly property int popupWidth: Theme.px(380)
    // Room around the cards for the shadow (the window is bigger than the cards; its input
    // mask only covers the cards).
    readonly property int pad: Theme.px(24)
    readonly property int maxCards: 6
    readonly property int defaultTimeoutMs: 5000

    // Monitor the popups show on: the focused one when the first popup of a batch appears
    // (re-picked each time the stack empties and refills), so they never jump while visible.
    property var popupScreen: null
    readonly property bool hasCards: cards.count > 0
    onHasCardsChanged: if (root.hasCards) root.popupScreen = ShellState.focusedScreen()

    // ── Model ───────────────────────────────────────────────
    // key (notification id) → live Notification object, for cards that are not leaving.
    property var live: ({})

    ListModel {
        id: cards
        // { key: int, leaving: bool }
    }

    function indexOfKey(key: int): int {
        for (let i = 0; i < cards.count; i++) if (cards.get(i).key === key) return i;
        return -1;
    }

    function sync(): void {
        const want = Notifs.popups.slice(0, root.maxCards);
        const wantKeys = want.map(n => n.id);
        // Cards no longer wanted start leaving (they remove themselves after the exit animation).
        for (let i = 0; i < cards.count; i++) {
            const c = cards.get(i);
            if (!c.leaving && wantKeys.indexOf(c.key) < 0) {
                delete root.live[c.key];
                cards.setProperty(i, "leaving", true);
            }
        }
        // New ones go right after the nearest newer card that is already shown (newest on top).
        for (let w = 0; w < want.length; w++) {
            const key = wantKeys[w];
            const existing = root.indexOfKey(key);
            if (existing >= 0) {
                if (cards.get(existing).leaving) {
                    // Came back (e.g. replaced): show it again.
                    root.live[key] = want[w];
                    cards.setProperty(existing, "leaving", false);
                }
                continue;
            }
            let at = 0;
            for (let p = w - 1; p >= 0; p--) {
                const prev = root.indexOfKey(wantKeys[p]);
                if (prev >= 0) { at = prev + 1; break; }
            }
            root.live[key] = want[w];
            cards.insert(at, { key: key, leaving: false });
        }
    }

    Connections {
        target: Notifs
        function onPopupsChanged(): void { root.sync() }
    }
    Component.onCompleted: root.sync()

    PanelWindow {
        id: win
        screen: root.popupScreen
        visible: root.hasCards
        color: "transparent"

        anchors {
            top: true
            right: true
        }
        // Cards start just below the bar; the pad above them is for the shadow. With the bar
        // at the bottom (Settings.barPosition) they sit 12 px from the top edge instead.
        margins.top: Theme.barAtBottom ? 0 : Math.max(0, Theme.islandBottom + Theme.gap - root.pad)

        WlrLayershell.namespace: "hyprshell-notifications"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        // Only the cards take input, not the transparent shadow margin.
        mask: Region { item: column }

        readonly property int screenW: win.screen?.width ?? 1920
        readonly property int cardW: Math.max(160, Math.min(root.popupWidth, win.screenW - Theme.gap * 3))
        implicitWidth: win.cardW + root.pad + (Theme.barAtBottom ? 12 : Theme.gap)
        implicitHeight: Math.max(1, column.implicitHeight + root.pad * 2)

        Column {
            id: column
            x: root.pad
            y: Theme.barAtBottom ? Math.min(root.pad, 12) : root.pad
            width: win.cardW
            spacing: Theme.gap

            // Cards around an added / removed one glide to their new place.
            move: Transition {
                enabled: !Theme.reduceMotion
                SpringAnimation {
                    properties: "y"
                    spring: Theme.springStiffness
                    damping: Theme.springDampingPanel
                    epsilon: 0.25
                }
            }

            Repeater {
                model: cards

                delegate: Item {
                    id: card
                    required property int key
                    required property bool leaving
                    required property int index

                    width: column.width
                    height: body.height

                    // Live notification while the card is shown; null once it leaves / closes.
                    property var notif: null
                    Component.onCompleted: {
                        card.notif = root.live[card.key] ?? null;
                        // Slide in from the right edge.
                        card.slide = 0;
                    }
                    onLeavingChanged: {
                        if (card.leaving) {
                            card.notif = null;
                            card.slide = card.offscreen;
                            removeTimer.restart();
                        } else {
                            removeTimer.stop();
                            card.notif = root.live[card.key] ?? null;
                            card.slide = 0;
                        }
                    }

                    // Last values shown (kept while the card slides out after the
                    // Notification object is gone).
                    property string appName: ""
                    property string summary: ""
                    property string bodyText: ""
                    property string image: ""
                    property string appIconName: ""
                    property bool critical: false
                    property int expireTimeout: -1
                    property var actionList: []
                    Binding on appName { when: !!card.notif; value: card.notif?.appName ?? ""; restoreMode: Binding.RestoreNone }
                    Binding on summary { when: !!card.notif; value: card.notif?.summary ?? ""; restoreMode: Binding.RestoreNone }
                    Binding on bodyText { when: !!card.notif; value: card.notif?.body ?? ""; restoreMode: Binding.RestoreNone }
                    Binding on image { when: !!card.notif; value: card.notif?.image ?? ""; restoreMode: Binding.RestoreNone }
                    Binding on critical {
                        when: !!card.notif
                        value: card.notif?.urgency === NotificationUrgency.Critical
                        restoreMode: Binding.RestoreNone
                    }
                    Binding on expireTimeout { when: !!card.notif; value: card.notif?.expireTimeout ?? -1; restoreMode: Binding.RestoreNone }
                    Binding on actionList {
                        when: !!card.notif
                        value: Array.from(card.notif?.actions ?? []).map(a => ({ text: a.text, identifier: a.identifier }))
                        restoreMode: Binding.RestoreNone
                    }
                    // app icon → desktop-entry hint → .desktop file guessed from the app name
                    Binding on appIconName {
                        when: !!card.notif
                        value: card.notif ? (card.notif.appIcon
                            || (card.notif.desktopEntry ? (DesktopEntries.byId(card.notif.desktopEntry)?.icon ?? "") : "")
                            || (card.notif.appName ? (DesktopEntries.heuristicLookup(card.notif.appName)?.icon ?? "") : "")) : ""
                        restoreMode: Binding.RestoreNone
                    }

                    function invokeAction(identifier: string): void {
                        const n = card.notif;
                        if (!n) return;
                        const a = Array.from(n.actions || []).find(x => x.identifier === identifier);
                        if (a) a.invoke();
                    }

                    // DBus expire_timeout is in ms; -1 = server default, 0 = never.
                    readonly property int timeoutMs: {
                        if (card.critical) return 0;
                        const t = card.expireTimeout;
                        if (t < 0) return root.defaultTimeoutMs;
                        if (t === 0) return 0;
                        return t < 100 ? t * 1000 : t; // tolerate seconds
                    }

                    // ── Motion ──
                    // Start off-screen to the right (Component.onCompleted moves it in).
                    readonly property real offscreen: win.cardW + Theme.gap + root.pad / 2
                    property real slide: card.offscreen
                    Behavior on slide { enabled: !Theme.reduceMotion; PanelSpring {} }
                    opacity: card.leaving ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: card.leaving ? Theme.exitMs : Theme.fadeInMs; easing.type: Easing.OutCubic } }

                    Timer {
                        id: removeTimer
                        interval: Theme.exitMs + 60
                        onTriggered: {
                            const i = root.indexOfKey(card.key);
                            if (i >= 0 && cards.get(i).leaving) cards.remove(i);
                        }
                    }

                    Timer {
                        running: !card.leaving && card.timeoutMs > 0 && !hoverWatch.hovered
                        interval: card.timeoutMs
                        onTriggered: if (card.notif) Notifs.hidePopup(card.notif)
                    }

                    GlassPanel {
                        id: body
                        x: Theme.reduceMotion ? 0 : card.slide
                        width: parent.width
                        height: content.implicitHeight + Theme.padding * 2 + Theme.px(4)
                        radius: Theme.radius + Theme.px(4)
                        fill: Theme.glassThick
                        edge: card.critical ? Qt.rgba(Theme.bad.r, Theme.bad.g, Theme.bad.b, 0.7) : Theme.glassEdge
                        shadowBlur: Theme.px(22)
                        shadowOffsetY: Theme.px(8)
                        scale: cardMouse.pressed ? Theme.pressScale : 1
                        Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

                        // Pause the expiry while the pointer is over the popup.
                        HoverHandler { id: hoverWatch }

                        MouseArea {
                            id: cardMouse
                            anchors.fill: parent
                            enabled: !card.leaving
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            // Left click dismisses; right click only hides the popup.
                            onClicked: mouse => {
                                if (!card.notif) return;
                                if (mouse.button === Qt.RightButton) Notifs.hidePopup(card.notif);
                                else card.notif.dismiss();
                            }
                        }

                        RowLayout {
                            id: content
                            anchors.fill: parent
                            anchors.margins: Theme.padding + Theme.px(2)
                            spacing: Theme.padding + Theme.px(2)

                            // Notification image (avatar, album art…) or the app icon with the
                            // AppIcon fallback chain (theme icon → path → letter tile).
                            Item {
                                visible: card.image !== "" || card.appIconName !== ""
                                Layout.alignment: Qt.AlignTop
                                Layout.preferredWidth: Theme.px(36)
                                Layout.preferredHeight: Theme.px(36)

                                ClippingRectangle {
                                    anchors.fill: parent
                                    visible: card.image !== ""
                                    // Concentric with the card (inset by its padding).
                                    radius: Theme.concentric(body.radius, Theme.padding + Theme.px(2))
                                    color: "transparent"
                                    Image {
                                        anchors.fill: parent
                                        source: card.image
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize.width: 72
                                        sourceSize.height: 72
                                        asynchronous: true
                                    }
                                }
                                AppIcon {
                                    anchors.fill: parent
                                    visible: card.image === ""
                                    size: Theme.px(36)
                                    icon: card.appIconName
                                    name: card.appName
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Theme.px(2)

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        Layout.fillWidth: true
                                        text: card.appName || "Powiadomienie"
                                        color: card.critical ? Theme.bad : Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall
                                        font.weight: Font.Medium
                                        font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: "󰅖"
                                        color: Theme.fgDim
                                        opacity: hoverWatch.hovered ? 1 : 0.5
                                        font.family: Theme.fontMono
                                        font.pixelSize: Theme.fontSize
                                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: card.summary
                                    visible: text !== ""
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize
                                    font.weight: Font.DemiBold
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: card.bodyText
                                    visible: text !== ""
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                    textFormat: Text.StyledText
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    onLinkActivated: link => Qt.openUrlExternally(link)
                                }

                                // Actions as small pills.
                                Flow {
                                    Layout.fillWidth: true
                                    Layout.topMargin: Theme.px(6)
                                    visible: card.actionList.length > 0
                                    spacing: Theme.px(6)

                                    Repeater {
                                        model: card.actionList

                                        delegate: Rectangle {
                                            id: actionBtn
                                            required property var modelData
                                            width: Math.min(actionText.implicitWidth + Theme.padding * 2, content.width)
                                            height: actionText.implicitHeight + Theme.px(10)
                                            radius: height / 2
                                            color: actionMouse.containsMouse
                                                ? Theme.surfaceHi
                                                : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.8)
                                            scale: actionMouse.pressed ? Theme.pressScale : 1
                                            Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
                                            Behavior on color { ColorAnimation { duration: Theme.animMs } }

                                            Text {
                                                id: actionText
                                                anchors.centerIn: parent
                                                width: Math.min(implicitWidth, parent.width - Theme.padding * 2)
                                                horizontalAlignment: Text.AlignHCenter
                                                text: actionBtn.modelData.text
                                                color: Theme.fg
                                                font.family: Theme.font
                                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                                font.weight: Font.Medium
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: actionMouse
                                                anchors.fill: parent
                                                enabled: !card.leaving
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: card.invokeAction(actionBtn.modelData.identifier)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
