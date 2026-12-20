import QtQuick
import QtQuick.Layouts
import "../../common"
import "../../services"

// Desktop GitHub contributions card (services/GitHub.qml): header (edit, @user chip,
// ‹ year › switcher, hover detail, total chip, refresh), a 53×7 heatmap of rounded squares
// tinted with the accent by level, month labels, and a smooth area chart of the weekly totals
// that peeks above the card's top edge. Without Settings.githubUser it asks for the name.
Item {
    id: root

    property real scaleFactor: 1
    // Largest width the card may take (the screen).
    property real maxWidth: Theme.px(900)
    // True while the name field is shown (the window then accepts keyboard focus).
    readonly property bool wantsKeyboard: root.editing || GitHub.user === ""

    function sp(v: real): real { return Math.round(v * root.scaleFactor) }

    property bool editing: false
    readonly property real pad: root.sp(Theme.px(16))
    readonly property real gap: Math.max(2, root.sp(Theme.px(3)))
    readonly property int cols: Math.max(53, GitHub.columns)
    readonly property real cell: Math.max(4, Math.min(root.sp(Theme.px(12)),
        Math.floor((root.maxWidth - root.pad * 2) / root.cols - root.gap)))
    readonly property real gridW: root.cols * (root.cell + root.gap) - root.gap
    readonly property real gridH: 7 * (root.cell + root.gap) - root.gap
    readonly property real peek: root.sp(Theme.px(44))
    readonly property bool hasUser: GitHub.user !== ""

    // Hovered day (index into GitHub.cells, -1 = none)
    property int hoverIndex: -1
    readonly property var hoverCell: root.hoverIndex >= 0 ? GitHub.cells[root.hoverIndex] : null

    implicitWidth: root.gridW + root.pad * 2
    implicitHeight: card.y + card.height

    function levelColor(c): color {
        if (!c) return Qt.rgba(0, 0, 0, 0);
        const a = Theme.accent;
        if (c.future) return Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.025);
        switch (c.level) {
        case 1: return Qt.rgba(a.r, a.g, a.b, 0.32);
        case 2: return Qt.rgba(a.r, a.g, a.b, 0.55);
        case 3: return Qt.rgba(a.r, a.g, a.b, 0.78);
        case 4: return a;
        default: return Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07);
        }
    }
    function detail(c): string {
        if (!c) return "";
        const date = c.day + " " + GitHub.monthsShort[c.month];
        if (c.count < 0) return (c.level > 0 ? "aktywność " + c.level + "/4" : "brak danych") + " • " + date;
        return c.count + " " + GitHub.plural(c.count) + " • " + date;
    }

    // ── Weekly area chart, peeking above the card ──
    Sparkline {
        visible: root.hasUser && GitHub.cells.length > 0
        x: card.x + root.pad
        width: root.gridW
        y: 0
        height: root.peek + root.sp(Theme.px(20))
        values: GitHub.weekly
        color: Theme.accent
        fillAlpha: 0.35
        lineWidth: Math.max(1.5, root.sp(Theme.px(2)))
    }

    // ── Card ──
    Rectangle {
        id: card
        y: root.peek
        width: root.implicitWidth
        height: col.implicitHeight + root.pad * 2
        radius: root.sp(Theme.radiusLarge)
        color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, Theme.reduceTransparency ? 0.98 : 0.92)
        border.width: 1
        border.color: Theme.glassEdge

        ColumnLayout {
            id: col
            x: root.pad
            y: root.pad
            width: root.gridW
            spacing: root.sp(Theme.px(12))

            // ── Header ──
            RowLayout {
                Layout.fillWidth: true
                spacing: root.sp(Theme.px(6))

                ActionButton {
                    code: 0xF03EB // pencil
                    size: root.sp(Theme.px(30))
                    variant: "ghost"
                    tip: "Zmień użytkownika"
                    tipBelow: true
                    visible: root.hasUser
                    checked: root.editing
                    onClicked: root.editing = !root.editing
                }

                // @user chip (GitHub mark + name)
                Rectangle {
                    visible: root.hasUser && !root.editing
                    implicitHeight: root.sp(Theme.px(28))
                    implicitWidth: userRow.implicitWidth + root.sp(Theme.px(18))
                    radius: height / 2
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)
                    Row {
                        id: userRow
                        anchors.centerIn: parent
                        spacing: root.sp(Theme.px(6))
                        Glyph { code: 0xF02A4; size: root.sp(Theme.fontSize); color: Theme.fg; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: GitHub.user
                            color: Theme.fg
                            font.family: Theme.fontMono
                            font.pixelSize: root.sp(Theme.fontSizeSmall + Theme.px(1))
                            font.weight: Font.Medium
                        }
                    }
                }

                // Name field (first run or editing)
                Rectangle {
                    visible: !root.hasUser || root.editing
                    Layout.fillWidth: !root.hasUser
                    Layout.preferredWidth: root.sp(Theme.px(220))
                    implicitHeight: root.sp(Theme.px(30))
                    radius: height / 2
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.8)
                    border.width: 1
                    border.color: nameInput.activeFocus ? Theme.accent : Theme.glassEdge
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: root.sp(Theme.px(12))
                        anchors.rightMargin: root.sp(Theme.px(4))
                        spacing: root.sp(Theme.px(6))
                        Glyph { code: 0xF02A4; size: root.sp(Theme.fontSize); color: Theme.fgDim }
                        TextInput {
                            id: nameInput
                            Layout.fillWidth: true
                            text: GitHub.user
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.bg
                            font.family: Theme.fontMono
                            font.pixelSize: root.sp(Theme.fontSizeSmall + Theme.px(1))
                            clip: true
                            validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9-]{0,39}/ }
                            onAccepted: root.saveUser()
                            Keys.onEscapePressed: event => { root.editing = false; text = GitHub.user; event.accepted = true; }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: nameInput.text === ""
                                text: "Twoja nazwa na GitHubie"
                                color: Theme.fgDim
                                font: nameInput.font
                            }
                        }
                        ActionButton {
                            code: 0xF012C // check
                            size: root.sp(Theme.px(24))
                            variant: "primary"
                            visible: nameInput.text !== ""
                            onClicked: root.saveUser()
                        }
                    }
                }

                // ‹ year ›
                Row {
                    visible: root.hasUser
                    spacing: root.sp(Theme.px(2))
                    ActionButton {
                        anchors.verticalCenter: parent.verticalCenter
                        code: 0xF0141
                        size: root.sp(Theme.px(26))
                        variant: "ghost"
                        enabledState: GitHub.year > 2008
                        onClicked: GitHub.year = GitHub.year - 1
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: GitHub.year
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: root.sp(Theme.fontSize)
                        font.weight: Font.DemiBold
                    }
                    ActionButton {
                        anchors.verticalCenter: parent.verticalCenter
                        code: 0xF0142
                        size: root.sp(Theme.px(26))
                        variant: "ghost"
                        enabledState: GitHub.year < GitHub.currentYear
                        onClicked: GitHub.year = GitHub.year + 1
                    }
                }

                Item { Layout.fillWidth: root.hasUser; implicitWidth: 1 }

                // Hover detail ("1 commit • 28 wrz") or status
                Text {
                    visible: root.hasUser
                    text: root.hoverCell ? root.detail(root.hoverCell)
                        : GitHub.error !== "" ? GitHub.error
                        : GitHub.loading ? "Pobieranie…" : ""
                    color: GitHub.error !== "" && !root.hoverCell ? Theme.bad : Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: root.sp(Theme.fontSizeSmall + Theme.px(1))
                    elide: Text.ElideRight
                    Layout.maximumWidth: root.gridW * 0.4
                }

                // Total chip
                Rectangle {
                    visible: root.hasUser && GitHub.cells.length > 0 && (GitHub.total >= 0 || GitHub.hasCounts)
                    implicitHeight: root.sp(Theme.px(28))
                    implicitWidth: totalText.implicitWidth + root.sp(Theme.px(18))
                    radius: height / 2
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                    Text {
                        id: totalText
                        anchors.centerIn: parent
                        text: GitHub.displayTotal + " " + GitHub.plural(GitHub.displayTotal)
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: root.sp(Theme.fontSizeSmall + Theme.px(1))
                        font.weight: Font.DemiBold
                    }
                }

                // Refresh (spins while loading)
                ActionButton {
                    id: refreshBtn
                    visible: root.hasUser
                    code: 0xF0450
                    size: root.sp(Theme.px(30))
                    variant: "ghost"
                    tip: "Odśwież"
                    tipBelow: true
                    onClicked: GitHub.refresh()
                    RotationAnimation on rotation {
                        running: GitHub.loading && !Theme.reduceMotion
                        loops: Animation.Infinite
                        from: 0; to: 360; duration: 900
                        onRunningChanged: if (!running) refreshBtn.rotation = 0
                    }
                }
            }

            // ── Heatmap ──
            Item {
                visible: root.hasUser
                Layout.preferredWidth: root.gridW
                Layout.preferredHeight: root.gridH

                Repeater {
                    model: GitHub.cells
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        x: modelData.col * (root.cell + root.gap)
                        y: modelData.row * (root.cell + root.gap)
                        width: root.cell
                        height: root.cell
                        radius: Math.max(2, root.cell * 0.28)
                        color: root.levelColor(modelData)
                        border.width: index === root.hoverIndex ? 1 : 0
                        border.color: Theme.fg
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onPositionChanged: mouse => {
                        const step = root.cell + root.gap;
                        const c = Math.floor(mouse.x / step), r = Math.floor(mouse.y / step);
                        const first = GitHub.cells.length > 0 ? GitHub.cells[0].row : 0;
                        const i = c * 7 + r - first;
                        root.hoverIndex = (r >= 0 && r < 7 && i >= 0 && i < GitHub.cells.length) ? i : -1;
                    }
                    onExited: root.hoverIndex = -1
                }

                Text {
                    anchors.centerIn: parent
                    visible: GitHub.cells.length > 0 && GitHub.fetchedAt <= 0 && GitHub.loading
                    text: "Pobieranie kalendarza…"
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: root.sp(Theme.fontSizeSmall)
                }
            }

            // Month labels + legend
            Item {
                visible: root.hasUser
                Layout.preferredWidth: root.gridW
                Layout.preferredHeight: root.sp(Theme.px(14))

                Repeater {
                    model: 12
                    Text {
                        required property int index
                        // Column of the 1st of the month.
                        readonly property var first: GitHub.cells.find(c => c.month === index && c.day === 1)
                        x: first ? first.col * (root.cell + root.gap) : 0
                        visible: !!first && x < root.gridW - root.sp(Theme.px(120))
                        text: GitHub.monthsShort[index]
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: root.sp(Theme.fontSizeSmall - Theme.px(1))
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.sp(Theme.px(3))
                    Text {
                        text: "mniej"
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: root.sp(Theme.fontSizeSmall - Theme.px(1))
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Repeater {
                        model: 5
                        Rectangle {
                            required property int index
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(4, root.cell * 0.8); height: width
                            radius: Math.max(2, width * 0.28)
                            color: root.levelColor({ level: index, future: false })
                        }
                    }
                    Text {
                        text: "więcej"
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: root.sp(Theme.fontSizeSmall - Theme.px(1))
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // First run hint
            Text {
                visible: !root.hasUser
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Publiczny kalendarz kontrybucji, bez tokena. Przeciągnij kartę, aby ją przesunąć."
                color: Theme.fgDim
                font.family: Theme.fontMono
                font.pixelSize: root.sp(Theme.fontSizeSmall)
            }
        }
    }

    function saveUser(): void {
        const u = nameInput.text.trim();
        if (u !== "") Settings.githubUser = u;
        root.editing = false;
    }
    onEditingChanged: if (root.editing) { nameInput.text = GitHub.user; nameInput.forceActiveFocus(); nameInput.selectAll(); }
}
