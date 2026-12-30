// A button with a word on it.
import QtQuick

Rectangle {
    id: button
    property string text
    property bool strong: false
    signal clicked

    width: label.width + 22
    height: 28
    radius: Theme.corner(height)
    color: strong ? Theme.accent : area.containsMouse ? Theme.line : Theme.box
    border.width: strong ? 0 : 1
    border.color: Theme.line
    Text {
        id: label
        anchors.centerIn: parent
        text: button.text
        color: button.strong ? Theme.accentText : Theme.text
        font.pixelSize: 12
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
}
