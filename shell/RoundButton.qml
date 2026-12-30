// A small round button with a picture; filled while it is on.
import QtQuick

Rectangle {
    id: button
    property string icon
    property bool on: false
    property bool usable: true
    property color colour: Theme.accent
    signal clicked

    width: 26
    height: 26
    radius: Theme.corner(height)
    opacity: usable ? 1 : 0.35
    color: on ? Qt.alpha(colour, 0.25) : area.containsMouse ? Qt.alpha(colour, 0.12) : "transparent"
    border.width: 1
    border.color: on ? colour : Qt.alpha(Theme.text, 0.3)

    Icon {
        anchors.centerIn: parent
        width: Math.round(button.height * 0.58)
        height: width
        name: button.icon
        colour: button.on ? button.colour : Theme.text
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.usable
        onClicked: button.clicked()
    }
}
