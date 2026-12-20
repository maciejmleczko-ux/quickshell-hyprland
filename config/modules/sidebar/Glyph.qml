import QtQuick
import "../../common"

// Nerd Font glyph by code point (Material Design Icons live in plane 15, U+F0000…, which
// can't be written as a \uXXXX escape). Example: Glyph { code: 0xF051B } (timer-outline).
Text {
    property int code: 0
    property real size: Theme.fontSizeLarge

    text: code > 0 ? String.fromCodePoint(code) : ""
    color: Theme.fg
    font.family: Theme.fontMono
    font.pixelSize: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
