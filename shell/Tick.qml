// A box to tick, with words beside it.
import QtQuick

Item {
    id: tick
    property string text
    property bool on
    signal clicked

    width: label.x + label.width
    height: 24
    Rectangle {
        id: box
        width: 20
        height: 20
        anchors.verticalCenter: parent.verticalCenter
        radius: Math.min(6, Theme.corner(height))
        color: tick.on ? Theme.accent : Theme.field
        border.width: tick.on ? 0 : 1
        border.color: Theme.line
        Text { anchors.centerIn: parent; visible: tick.on; text: "\u2713"; color: Theme.accentText; font.pixelSize: 14; font.bold: true }
    }
    Text {
        id: label
        x: 28
        anchors.verticalCenter: parent.verticalCenter
        text: tick.text
        color: Theme.text
        font.pixelSize: 12
    }
    MouseArea { anchors.fill: parent; onClicked: tick.clicked() }
}
