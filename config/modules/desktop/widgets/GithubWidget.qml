import QtQuick
import ".."
import "../../../common"

// "github": the contributions card (GitHubCard.qml, services/GitHub.qml). The user name is
// typed into the card itself (Settings.githubUser).
WidgetBase {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    wantsKeyboard: card.wantsKeyboard && !root.preview && !root.editing

    GitHubCard {
        id: card
        // GitHubCard sizes through Theme.px (uiScale included) – sc includes uiScale too.
        scaleFactor: root.sc / Math.max(0.01, Theme.uiScale)
        maxWidth: root.areaWidth * 0.94
        enabled: !root.preview && !root.editing
    }
}
