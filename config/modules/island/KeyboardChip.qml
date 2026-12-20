import QtQuick
import "../../common"
import "../../services"

// Keyboard layout code ("PL", "EN"); click = next layout on every keyboard.
// Hidden with a single layout.
BarButton {
    visible: KeyboardLayout.multiple && KeyboardLayout.code !== ""
    label: KeyboardLayout.code
    labelColor: Theme.fgDim
    onClicked: KeyboardLayout.next()
}
