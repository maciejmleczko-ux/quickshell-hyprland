import QtQuick
import "../../common"
import "../../services"

// Volume pill (default PipeWire sink): accent while unmuted, surface when muted.
// Click mutes, scroll changes the volume by 5 %.
StatusPill {
    readonly property int percent: Math.round(Audio.volume * 100)

    visible: Audio.ready
    filled: !Audio.muted
    icon: Audio.muted ? "󰝟" : percent >= 66 ? "󰕾" : percent >= 33 ? "󰖀" : "󰕿"
    label: Audio.muted ? "" : percent + "%"

    onClicked: Audio.toggleMute()
    onScrolled: delta => Audio.changeVolume(delta > 0 ? 0.05 : -0.05)
}
