import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"
import "../settings" as S

// First-run welcome. Opens by itself on the first start (services/Welcome.qml – no
// ~/.local/state/hyprshell/welcome.json yet) and again with
//     qs -c hyprshell ipc call shell showWelcome     or  settings → Pulpit → O programie.
//
// The island first morphs into a greeting ("Cześć, <imię>!", ShellState.welcomeGreeting,
// IslandWindow "greet"), then the screen dims and a glass card drops out of the island with
// five steps: welcome · theme (ThemeGrid) · bar style and scale · key shortcuts · desktop
// widgets teaser. ← / → or the dots move between steps, Esc skips; finishing or skipping
// marks the welcome as shown.
Scope {
    id: root

    readonly property int steps: 5
    property int step: 0
    // Cards appear after the island greeting.
    property bool cards: false

    function finish(thenEdit: bool): void {
        Welcome.markShown();
        ShellState.welcomeGreeting = false;
        ShellState.welcomeOpen = false;
        if (thenEdit) Qt.callLater(() => ShellState.toggleDesktopEdit());
    }
    function go(i: int): void { root.step = Math.max(0, Math.min(root.steps - 1, i)) }

    Connections {
        target: ShellState
        function onWelcomeOpenChanged(): void {
            if (ShellState.welcomeOpen) {
                root.step = 0;
                root.cards = false;
                ShellState.welcomeGreeting = true;
                greetTimer.restart();
            } else {
                greetTimer.stop();
                ShellState.welcomeGreeting = false;
                root.cards = false;
            }
        }
    }
    Timer {
        id: greetTimer
        interval: Theme.reduceMotion ? 900 : 1900
        onTriggered: {
            ShellState.welcomeGreeting = false;
            root.cards = ShellState.welcomeOpen;
        }
    }

    Presence {
        id: presence
        open: root.cards
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-welcome"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: win.presented ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.presented ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: win.ready = true
            readonly property bool presented: win.ready && root.cards
            onPresentedChanged: if (win.presented) keys.forceActiveFocus()

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, Theme.reduceTransparency ? 0.75 : 0.5)
                opacity: win.presented ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: win.presented ? 420 : Theme.fadeOutMs } }
                MouseArea { anchors.fill: parent } // modal
            }

            FocusScope {
                id: keys
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) root.finish(false);
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown) root.go(root.step + 1);
                    else if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp) root.go(root.step - 1);
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        if (root.step === root.steps - 1) root.finish(false); else root.go(root.step + 1);
                    } else return;
                    event.accepted = true;
                }
            }

            GlassPanel {
                id: card
                motion: true
                shown: win.presented
                originX: win.width / 2
                originY: Theme.barAtBottom ? win.height - Theme.islandBottom : Theme.islandBottom
                width: Math.round(Math.min(Theme.px(820), win.width - Theme.px(48)))
                height: Math.round(Math.min(Theme.px(600), win.height - Theme.islandBottom - Theme.px(60)))
                x: Math.round((win.width - width) / 2)
                y: Math.round(Math.max(Theme.islandBottom + Theme.px(24), (win.height - height) / 2))
                radius: Theme.radiusLarge + Theme.px(6)

                MouseArea { anchors.fill: parent }

                // Pages side by side; the strip springs to the current step.
                Item {
                    id: viewport
                    anchors.fill: parent
                    anchors.bottomMargin: footer.height
                    clip: true
                    Row {
                        id: strip
                        property real pos: root.step
                        Behavior on pos { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.002 } }
                        x: -strip.pos * viewport.width
                        Repeater {
                            model: [stepHello, stepTheme, stepBar, stepKeys, stepDesk]
                            Loader {
                                required property var modelData
                                required property int index
                                width: viewport.width
                                height: viewport.height
                                sourceComponent: modelData
                                opacity: Math.max(0, 1 - Math.abs(strip.pos - index) * 1.4)
                            }
                        }
                    }
                }

                // ── Footer: skip · dots · back / next ──
                Item {
                    id: footer
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Theme.px(68)
                    Rectangle { width: parent.width; height: 1; color: Theme.glassEdge }

                    S.PillButton {
                        x: Theme.px(22)
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Pomiń"
                        visible: root.step < root.steps - 1
                        onClicked: root.finish(false)
                    }
                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.px(8)
                        Repeater {
                            model: root.steps
                            Rectangle {
                                required property int index
                                width: index === root.step ? Theme.px(22) : Theme.px(8)
                                height: Theme.px(8)
                                radius: height / 2
                                color: index === root.step ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
                                Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
                                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                MouseArea { anchors.fill: parent; anchors.margins: -Theme.px(4); cursorShape: Qt.PointingHandCursor; onClicked: root.go(index) }
                            }
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.px(22)
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.px(8)
                        S.PillButton {
                            visible: root.step > 0
                            text: "Wstecz"
                            icon: 0xF004D
                            onClicked: root.go(root.step - 1)
                        }
                        Rectangle {
                            id: next
                            readonly property bool last: root.step === root.steps - 1
                            width: nextText.implicitWidth + Theme.px(34)
                            height: Theme.px(34)
                            radius: height / 2
                            color: nextMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                            scale: nextMouse.pressed ? Theme.pressScale : 1
                            Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                            Text {
                                id: nextText
                                anchors.centerIn: parent
                                text: next.last ? "Zaczynamy" : root.step === 0 ? "Zaczynajmy" : "Dalej"
                                color: Theme.bg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.DemiBold
                            }
                            MouseArea {
                                id: nextMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: next.last ? root.finish(false) : root.go(root.step + 1)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Steps ───────────────────────────────────────────────
    component Heading: ColumnLayout {
        property string title: ""
        property string text: ""
        Layout.fillWidth: true
        spacing: Theme.px(6)
        Text {
            text: parent.title
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontPx(26)
            font.weight: Font.Bold
            font.letterSpacing: -0.02 * Theme.fontPx(26)
        }
        Text {
            Layout.fillWidth: true
            visible: text !== ""
            text: parent.text
            color: Theme.fgDim
            wrapMode: Text.Wrap
            font.family: Theme.font
            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
            lineHeight: 1.2
        }
    }
    component Page: ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.px(36)
        anchors.topMargin: Theme.px(32)
        spacing: Theme.px(18)
    }

    Component {
        id: stepHello
        Item {
            id: hello
            property real p: 0
            Component.onCompleted: p = 1
            Behavior on p { enabled: !Theme.reduceMotion; NumberAnimation { duration: 1100; easing.type: Easing.OutCubic } }
            ColumnLayout {
                anchors.centerIn: parent
                width: parent.width - Theme.px(80)
                spacing: Theme.px(16)
                Logo {
                    Layout.alignment: Qt.AlignHCenter
                    size: Theme.px(104)
                    vertical: true
                    progress: hello.p
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.px(6)
                    text: "Cześć" + (Welcome.firstName !== "" ? ", " + Welcome.firstName : "") + "! Witaj w " + Theme.shellName
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontPx(24)
                    font.weight: Font.DemiBold
                }
                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "Pasek z Dynamic Island, launcher, powiadomienia, tapety, motywy i widżety na pulpicie – "
                        + "wszystko w jednej powłoce dla Hyprlanda. W czterech krokach ustawisz najważniejsze rzeczy; "
                        + "każdą z nich zmienisz później w ustawieniach (SUPER + ,)."
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                    lineHeight: 1.25
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: Welcome.version !== ""
                    text: "wersja " + Welcome.version
                    color: Theme.fgDim
                    opacity: 0.7
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }

    Component {
        id: stepTheme
        Item {
            Page {
                Heading { title: "Wybierz motyw"; text: "Kolory całej powłoki razem z pasującą tapetą. „Z tapety” dobiera barwy do obecnego tła." }
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: grid.implicitHeight + Theme.px(8)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    S.ThemeGrid { id: grid; x: Theme.px(4); y: Theme.px(4); width: parent.width - Theme.px(8) }
                }
            }
        }
    }

    Component {
        id: stepBar
        Item {
            Page {
                Heading { title: "Pasek i skala"; text: "Pływająca wyspa albo klasyczny pasek od krawędzi do krawędzi – zmiany widać od razu." }
                Item { Layout.preferredHeight: Theme.px(4) }
                Repeater {
                    model: [
                        { label: "Styl paska", desc: "Wyspa morfuje w odtwarzacz, pogodę i powiadomienia", kind: "style" },
                        { label: "Położenie", desc: "Panele wysuwają się zawsze od strony paska", kind: "pos" },
                        { label: "Sekundy w zegarze", desc: "", kind: "secs" },
                        { label: "Skala interfejsu", desc: "Wszystkie rozmiary i czcionki powłoki", kind: "scale" }
                    ]
                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredWidth: 4000 // fill: clamped to the page
                        spacing: Theme.px(16)
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: Theme.px(2)
                            Text { text: modelData.label; color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontSize + Theme.fontPx(1); font.weight: Font.Medium }
                            Text { visible: text !== ""; text: modelData.desc; color: Theme.fgDim; font.family: Theme.font; font.pixelSize: Theme.fontSizeSmall }
                        }
                        S.SegmentedControl {
                            visible: modelData.kind === "style"
                            model: ["Wyspa", "Płaski"]
                            currentIndex: Settings.barStyle === "flat" ? 1 : 0
                            onSelected: i => Settings.barStyle = i === 1 ? "flat" : "island"
                        }
                        S.SegmentedControl {
                            visible: modelData.kind === "pos"
                            model: ["Góra", "Dół"]
                            currentIndex: Settings.barPosition === "bottom" ? 1 : 0
                            onSelected: i => Settings.barPosition = i === 1 ? "bottom" : "top"
                        }
                        S.Toggle {
                            visible: modelData.kind === "secs"
                            checked: Settings.showSeconds !== false
                            onToggled: v => Settings.showSeconds = v
                        }
                        Text {
                            visible: modelData.kind === "scale"
                            text: Math.round(scaleSlider.liveValue * 100) + " %"
                            color: scaleSlider.dragging ? Theme.accent : Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                        }
                        S.ValueSlider {
                            id: scaleSlider
                            visible: modelData.kind === "scale"
                            enabled: !Theme.uiScaleFromEnv
                            implicitWidth: Theme.px(200)
                            from: 0.75; to: 1.75; stepSize: 0.05
                            ticks: [1]
                            value: Number(Settings.uiScale) || 1
                            onCommitted: v => Settings.uiScale = v
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
    }

    Component {
        id: stepKeys
        Item {
            id: keysPage
            // Mirrors hypr/hyprshell.conf (and the cheat sheet).
            readonly property var binds: [
                [["SUPER", "D"], "Launcher aplikacji (też SUPER + Spacja)"],
                [["SUPER", ","], "Ustawienia"],
                [["SUPER", "W"], "Tapety"],
                [["SUPER", "T"], "Motywy"],
                [["SUPER", "A"], "Panel boczny: minutnik, notatki, kalendarz"],
                [["SUPER", "O"], "Panel multimediów"],
                [["SUPER", "CTRL", "E"], "Edycja pulpitu i widżety"],
                [["SUPER", "/"], "Ściąga ze wszystkimi skrótami"],
                [["SUPER", "Esc"], "Menu zasilania"]
            ]
            Page {
                Heading { title: "Najważniejsze skróty"; text: "Resztę znajdziesz w ściądze – SUPER + / w każdej chwili." }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: Theme.px(28)
                    rowSpacing: Theme.px(12)
                    Repeater {
                        model: keysPage.binds
                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            spacing: Theme.px(10)
                            Row {
                                spacing: Theme.px(4)
                                Layout.preferredWidth: Theme.px(150)
                                Repeater {
                                    model: modelData[0]
                                    Rectangle {
                                        required property var modelData
                                        width: Math.max(Theme.px(30), kc.implicitWidth + Theme.px(16))
                                        height: Theme.px(30)
                                        radius: Theme.radiusSmall
                                        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                                        border.width: 1
                                        border.color: Theme.glassEdge
                                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: Theme.px(2); radius: parent.radius; color: Qt.rgba(0, 0, 0, 0.25) }
                                        Text {
                                            id: kc
                                            anchors.centerIn: parent
                                            text: modelData === "SUPER" ? "Super" : modelData === "CTRL" ? "Ctrl" : modelData
                                            color: Theme.fg
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                            font.weight: Font.Medium
                                        }
                                    }
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: modelData[1]
                                color: Theme.fg
                                wrapMode: Text.Wrap
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                        }
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
    }

    Component {
        id: stepDesk
        Item {
            Page {
                Heading {
                    title: "Twój pulpit, twoje widżety"
                    text: "Gdy na obszarze roboczym nie ma okien, na dole pojawia się „Dostosuj pulpit” (albo SUPER + CTRL + E, "
                        + "albo prawy klik na pulpicie). Dodasz tam zegary, statystyki systemu, wizualizer muzyki, pogodę, "
                        + "kalendarz i karteczki – przeciągasz je jak ikony."
                }
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.px(6)
                    spacing: Theme.px(14)
                    Repeater {
                        model: [[0xF0E97, "Zegary"], [0xF0A07, "System"], [0xF0128, "Wizualizer"], [0xF0595, "Pogoda"], [0xF0E17, "Kalendarz"], [0xF039B, "Notatki"]]
                        Rectangle {
                            required property var modelData
                            required property int index
                            width: Theme.px(96)
                            height: Theme.px(96)
                            radius: Theme.radius
                            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
                            border.width: 1
                            border.color: Theme.glassEdge
                            Column {
                                anchors.centerIn: parent
                                spacing: Theme.px(8)
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: String.fromCodePoint(modelData[0])
                                    color: index % 2 ? Theme.accentAlt : Theme.accent
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontPx(30)
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData[1]
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                            }
                        }
                    }
                }
                S.PillButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.px(10)
                    text: "Dostosuj pulpit teraz"
                    icon: 0xF03EB
                    variant: "accent"
                    onClicked: root.finish(true)
                }
                Item { Layout.fillHeight: true }
            }
        }
    }
}
