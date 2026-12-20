import QtQuick
import "../../common"

// "Przywróć domyślne" with an inline confirm step instead of a dialog: the first click turns
// it into a red "Na pewno? Kliknij ponownie" for 4 s, a second click within that time fires
// `confirmed`.
PillButton {
    id: root

    property string label: "Przywróć domyślne"
    property bool armed: false
    signal confirmed()

    icon: 0xF0450 // refresh
    text: root.armed ? "Na pewno? Kliknij ponownie" : root.label
    variant: root.armed ? "danger" : "tonal"

    onClicked: {
        if (root.armed) {
            root.armed = false;
            disarm.stop();
            root.confirmed();
        } else {
            root.armed = true;
            disarm.restart();
        }
    }

    Timer {
        id: disarm
        interval: 4000
        onTriggered: root.armed = false
    }
}
