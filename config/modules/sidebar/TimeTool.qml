import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../services"

// "Czas": countdown timer, stopwatch and Pomodoro (state in services/Timers.qml).
// Layout: segmented control → context line → huge monospace readout → progress →
// (presets) → action buttons → laps / details.
Item {
    id: root

    // "timer" | "stopwatch" | "pomodoro"
    property string tab: "timer"
    signal tabRequested(string tab)

    readonly property var tabs: ["timer", "stopwatch", "pomodoro"]
    readonly property int tabIndex: Math.max(0, root.tabs.indexOf(root.tab))

    // Centisecond ticks only while the stopwatch readout is on screen.
    readonly property bool wantPrecise: root.visible && root.tab === "stopwatch" && Timers.swRunning
    property bool holdsPrecise: false
    onWantPreciseChanged: root.syncPrecise()
    Component.onCompleted: root.syncPrecise()
    Component.onDestruction: if (root.holdsPrecise) Timers.preciseClients--
    function syncPrecise(): void {
        if (root.wantPrecise && !root.holdsPrecise) { Timers.preciseClients++; root.holdsPrecise = true; }
        else if (!root.wantPrecise && root.holdsPrecise) { Timers.preciseClients--; root.holdsPrecise = false; }
    }

    // Typing a custom duration (click the readout of the timer, or press E).
    property bool editing: false
    function startEditing(): void {
        if (root.tab !== "timer" || Timers.timerRunning) return;
        root.editing = true;
        editor.text = Timers.formatClock(Timers.timerPaused ? Timers.timerLeft : Timers.timerDuration, true);
        editor.forceActiveFocus();
        editor.selectAll();
    }
    function commitEditing(): void {
        const ms = Timers.parseDuration(editor.text);
        if (ms > 0) Timers.setTimerDuration(ms);
        root.editing = false;
        root.focusReturned();
    }
    signal focusReturned()

    function endTime(msLeft: real): string {
        return Qt.formatTime(new Date(Date.now() + msLeft), "HH:mm");
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.px(14)

        Segmented {
            Layout.fillWidth: true
            model: ["Minutnik", "Stoper", "Pomodoro"]
            badges: [Timers.timerRunning, Timers.swRunning, Timers.pomoRunning]
            currentIndex: root.tabIndex
            onSelected: i => root.tabRequested(root.tabs[i])
        }

        // ── Readout card ──
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: readoutCol.implicitHeight + Theme.px(36)
            radius: Theme.radius
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.35)
            border.width: 1
            border.color: Theme.glassEdge

            ColumnLayout {
                id: readoutCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Theme.px(16)
                spacing: Theme.px(10)

                // Context line
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.px(8)

                    Rectangle {
                        implicitWidth: ctxText.implicitWidth + Theme.px(16)
                        implicitHeight: ctxText.implicitHeight + Theme.px(6)
                        radius: height / 2
                        color: root.tab === "pomodoro" && Timers.pomoPhase !== "work"
                            ? Qt.rgba(Theme.good.r, Theme.good.g, Theme.good.b, 0.16)
                            : Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                        Text {
                            id: ctxText
                            anchors.centerIn: parent
                            text: root.tab === "timer" ? (Timers.timerRunning ? "odlicza" : Timers.timerFinished ? "koniec" : Timers.timerPaused ? "pauza" : "gotowy")
                                : root.tab === "stopwatch" ? (Timers.swRunning ? "mierzy" : Timers.swElapsed > 0 ? "pauza" : "gotowy")
                                : Timers.phaseLabel(Timers.pomoPhase).toLowerCase()
                            color: root.tab === "pomodoro" && Timers.pomoPhase !== "work" ? Theme.good : Theme.accent
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall
                            font.weight: Font.DemiBold
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Pomodoro: cycle dots
                    Row {
                        visible: root.tab === "pomodoro"
                        spacing: Theme.px(5)
                        Repeater {
                            model: Timers.pomoCycleLength
                            Rectangle {
                                required property int index
                                width: Theme.px(8); height: width; radius: width / 2
                                color: index < Timers.pomoDots ? Theme.accent : "transparent"
                                border.width: 1
                                border.color: index < Timers.pomoDots ? Theme.accent : Theme.fgDim
                            }
                        }
                    }
                    Text {
                        visible: root.tab !== "pomodoro"
                        text: root.tab === "timer"
                            ? (Timers.timerRunning ? "koniec o " + root.endTime(Timers.timerLeft) : "")
                            : (Timers.laps.length > 0 ? "okrążenia: " + Timers.laps.length : "")
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                // Huge readout. JetBrains Mono advances 0.6 em, so the size that fits is exact.
                Item {
                    id: readout
                    Layout.fillWidth: true
                    implicitHeight: Math.round(mainText.font.pixelSize * 1.15)

                    readonly property string mainPart: root.tab === "timer" ? Timers.formatClock(Timers.timerLeft, true)
                        : root.tab === "pomodoro" ? Timers.formatClock(Timers.pomoLeft, true)
                        : Timers.formatClock(Timers.swElapsed, false)
                    readonly property string fracPart: root.tab === "stopwatch"
                        ? "." + Timers.pad2(Math.floor(Timers.swElapsed / 10) % 100) : ""
                    readonly property real fitSize: Math.min(Theme.px(72),
                        width / Math.max(5, (mainPart.length + fracPart.length) * 0.6 + 0.2))

                    Row {
                        anchors.centerIn: parent
                        visible: !root.editing
                        Text {
                            id: mainText
                            text: readout.mainPart
                            color: root.tab === "timer" && Timers.timerFinished ? Theme.accent : Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: readout.fitSize
                            font.weight: Font.Medium
                            font.letterSpacing: -0.02 * readout.fitSize
                        }
                        Text {
                            text: readout.fracPart
                            visible: text !== ""
                            anchors.baseline: mainText.baseline
                            color: Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: readout.fitSize
                            font.weight: Font.Medium
                            font.letterSpacing: -0.02 * readout.fitSize
                        }
                    }

                    // Finished timer: soft pulse.
                    SequentialAnimation on opacity {
                        running: root.tab === "timer" && Timers.timerFinished && !Theme.reduceMotion
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        NumberAnimation { to: 0.45; duration: 600; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutQuad }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.tab === "timer" && !Timers.timerRunning && !root.editing
                        cursorShape: enabled ? Qt.IBeamCursor : Qt.ArrowCursor
                        onClicked: root.startEditing()
                    }

                    // Custom duration: "90" (min), "1:30", "1h20m", "45s"
                    TextInput {
                        id: editor
                        anchors.centerIn: parent
                        width: parent.width
                        visible: root.editing
                        horizontalAlignment: TextInput.AlignHCenter
                        color: Theme.fg
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.bg
                        font.family: Theme.fontMono
                        font.pixelSize: Math.min(Theme.px(56), readout.fitSize)
                        font.weight: Font.Medium
                        maximumLength: 12
                        onAccepted: root.commitEditing()
                        onActiveFocusChanged: if (!activeFocus && root.editing) root.commitEditing()
                        Keys.onEscapePressed: event => { root.editing = false; root.focusReturned(); event.accepted = true; }
                    }
                }

                // Progress (timer / Pomodoro)
                Rectangle {
                    Layout.fillWidth: true
                    visible: root.tab !== "stopwatch"
                    implicitHeight: Theme.px(4)
                    radius: height / 2
                    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                    Rectangle {
                        height: parent.height
                        radius: parent.radius
                        width: parent.width * Math.max(0, Math.min(1, root.tab === "timer" ? Timers.timerProgress : Timers.pomoProgress))
                        color: root.tab === "pomodoro" && Timers.pomoPhase !== "work" ? Theme.good : Theme.accent
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.editing
                    horizontalAlignment: Text.AlignHCenter
                    text: "Enter zapisuje · np. 90, 1:30, 1h20m, 45s"
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }

        // ── Timer presets + fine adjust ──
        RowLayout {
            Layout.fillWidth: true
            visible: root.tab === "timer"
            spacing: Theme.px(6)

            ActionButton {
                code: 0xF0374 // minus
                size: Theme.px(36)
                tip: "−1 min"
                onClicked: Timers.adjustTimer(-60000)
            }
            Repeater {
                model: Timers.presets
                delegate: Rectangle {
                    id: chip
                    required property int modelData
                    readonly property bool current: Timers.timerDuration === chip.modelData * 60000
                    Layout.fillWidth: true
                    implicitHeight: Theme.px(36)
                    radius: height / 2
                    color: chip.current ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                        : chipMouse.containsMouse ? Theme.surfaceHi
                        : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.75)
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                    scale: chipMouse.pressed ? Theme.pressScale : 1
                    Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                    Text {
                        anchors.centerIn: parent
                        text: chip.modelData + "m"
                        color: chip.current ? Theme.accent : Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        id: chipMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Timers.startTimer(chip.modelData)
                    }
                }
            }
            ActionButton {
                code: 0xF0415 // plus
                size: Theme.px(36)
                tip: "+1 min"
                onClicked: Timers.adjustTimer(60000)
            }
        }

        // ── Actions ──
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.px(14)

            // Reset
            ActionButton {
                anchors.verticalCenter: parent.verticalCenter
                code: 0xF0450 // refresh
                size: Theme.px(52)
                round: false
                tip: "Wyzeruj (R)"
                enabledState: root.tab === "timer" ? (Timers.timerRunning || Timers.timerPaused || Timers.timerFinished)
                    : root.tab === "stopwatch" ? Timers.swElapsed > 0 || Timers.laps.length > 0
                    : Timers.pomoStarted
                onClicked: {
                    if (root.tab === "timer") Timers.resetTimer();
                    else if (root.tab === "stopwatch") Timers.resetStopwatch();
                    else Timers.resetPomodoro();
                }
            }

            // Play / pause
            ActionButton {
                anchors.verticalCenter: parent.verticalCenter
                readonly property bool active: root.tab === "timer" ? Timers.timerRunning
                    : root.tab === "stopwatch" ? Timers.swRunning : Timers.pomoRunning
                code: active ? 0xF03E4 : 0xF040A // pause / play
                variant: "primary"
                size: Theme.px(68)
                glyphSize: Theme.px(30)
                round: false
                implicitWidth: Theme.px(104)
                tip: active ? "Pauza (Spacja)" : "Start (Spacja)"
                onClicked: {
                    if (root.tab === "timer") Timers.toggleTimer();
                    else if (root.tab === "stopwatch") Timers.toggleStopwatch();
                    else Timers.togglePomodoro();
                }
            }

            // Lap / skip / +5 min
            ActionButton {
                anchors.verticalCenter: parent.verticalCenter
                code: root.tab === "stopwatch" ? 0xF023B : root.tab === "pomodoro" ? 0xF04AD : 0xF0415
                label: root.tab === "timer" ? "5" : ""
                size: Theme.px(52)
                implicitWidth: Theme.px(52)
                tip: root.tab === "stopwatch" ? "Okrążenie (L)" : root.tab === "pomodoro" ? "Pomiń fazę (S)" : "+5 min"
                enabledState: root.tab === "stopwatch" ? Timers.swRunning : true
                onClicked: {
                    if (root.tab === "stopwatch") Timers.lap();
                    else if (root.tab === "pomodoro") Timers.skipPomodoro();
                    else Timers.adjustTimer(5 * 60000);
                }
            }
        }

        // ── Laps (stopwatch) ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: lapList
                anchors.fill: parent
                visible: root.tab === "stopwatch"
                clip: true
                spacing: Theme.px(2)
                boundsBehavior: Flickable.StopAtBounds
                // Newest first.
                model: Timers.laps.length
                readonly property var splits: {
                    const l = Timers.laps, out = [];
                    for (let i = 0; i < l.length; i++) out.push(l[i] - (i > 0 ? l[i - 1] : 0));
                    return out;
                }
                readonly property real best: lapList.splits.length > 1 ? Math.min(...lapList.splits) : -1
                readonly property real worst: lapList.splits.length > 1 ? Math.max(...lapList.splits) : -1

                delegate: Rectangle {
                    id: lapRow
                    required property int index
                    readonly property int lapIndex: Timers.laps.length - 1 - lapRow.index
                    readonly property real split: lapList.splits[lapRow.lapIndex] ?? 0
                    width: lapList.width
                    height: Theme.px(34)
                    radius: Theme.radiusSmall
                    color: lapRow.index % 2 === 0 ? Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.35) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.px(12)
                        anchors.rightMargin: Theme.px(12)
                        Text {
                            text: "#" + Timers.pad2(lapRow.lapIndex + 1)
                            color: Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "+" + Timers.formatPrecise(lapRow.split)
                            color: lapRow.split === lapList.best ? Theme.good : lapRow.split === lapList.worst ? Theme.bad : Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        }
                        Text {
                            Layout.leftMargin: Theme.px(14)
                            text: Timers.formatPrecise(Timers.laps[lapRow.lapIndex] ?? 0)
                            color: Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: lapList.count === 0
                    text: "L lub ⚑ zapisuje okrążenie"
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            // Pomodoro: durations and progress of the day
            Column {
                visible: root.tab === "pomodoro"
                width: parent.width
                spacing: Theme.px(8)
                Repeater {
                    model: [
                        { k: "work", t: "Praca", m: Settings.pomodoroWork },
                        { k: "short", t: "Krótka przerwa", m: Settings.pomodoroShortBreak },
                        { k: "long", t: "Długa przerwa (co 4.)", m: Settings.pomodoroLongBreak }
                    ]
                    delegate: RowLayout {
                        required property var modelData
                        width: parent.width
                        Rectangle {
                            implicitWidth: Theme.px(6); implicitHeight: implicitWidth; radius: implicitWidth / 2
                            color: Timers.pomoPhase === modelData.k ? Theme.accent : Theme.surfaceHi
                        }
                        Text {
                            Layout.fillWidth: true
                            text: modelData.t
                            color: Timers.pomoPhase === modelData.k ? Theme.fg : Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        }
                        Text {
                            text: modelData.m + " min"
                            color: Theme.fgDim
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                        }
                    }
                }
                Text {
                    topPadding: Theme.px(6)
                    text: "Ukończone sesje: " + Timers.pomoCompleted
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }

            // Timer: hint
            Text {
                visible: root.tab === "timer"
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Kliknij czas, aby wpisać własny (E). ↑/↓ zmienia o minutę."
                color: Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
            }
        }
    }
}
