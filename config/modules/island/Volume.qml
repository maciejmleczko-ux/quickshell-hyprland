import QtQuick
import "../../common"
import "../../services"

// Default sink volume (shared Audio service). Scroll to change, click to mute.
BarButton {
    readonly property int percent: Math.round(Audio.volume * 100)

    visible: Audio.ready
    icon: Audio.muted ? "󰝟" : percent >= 66 ? "󰕾" : percent >= 33 ? "󰖀" : "󰕿"
    iconColor: Audio.muted ? Theme.fgDim : Theme.accent
    label: Audio.muted ? "wyciszony" : percent + "%"
    labelMono: !Audio.muted

    onClicked: Audio.toggleMute()
    onScrolled: delta => Audio.changeVolume(delta > 0 ? 0.05 : -0.05)
}
