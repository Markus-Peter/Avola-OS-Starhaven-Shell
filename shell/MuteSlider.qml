// A level with a round button in front that switches it off and on.
import QtQuick

Row {
    id: row
    property string title
    property string icon            // the picture "<icon>-off" is the crossed-out one
    property var audio
    readonly property bool muted: audio?.muted ?? false
    signal moved

    width: parent.width
    spacing: 12

    Rectangle {
        id: button
        width: 36
        height: 36
        anchors.verticalCenter: parent.verticalCenter
        radius: Theme.corner(height)
        color: row.muted ? Theme.warning : area.containsMouse ? Theme.line : Theme.box
        border.width: row.muted ? 0 : 1
        border.color: Theme.line
        Icon {
            anchors.centerIn: parent
            width: 20
            height: 20
            name: row.muted ? row.icon + "-off" : row.icon
            colour: row.muted ? (Theme.contrast(Qt.color("#000000"), Theme.warning) > 4.5 ? "#0a0a0a" : "#ffffff") : Theme.accent
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: row.audio.muted = !row.audio.muted
        }
    }
    Slider {
        width: row.width - button.width - row.spacing
        title: row.title
        off: row.muted
        value: Math.round((row.audio?.volume ?? 0) * 100)
        shown: row.muted ? L.t("off") : value + " %"
        onMoved: v => { row.audio.volume = v / 100; row.moved(); }
    }
}
