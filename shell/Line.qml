// One clickable line in a pop-up.
import QtQuick

Rectangle {
    id: line
    property string label
    property string detail: ""
    property bool on: false
    property color colour: Theme.text
    signal clicked

    width: parent ? parent.width : 0
    height: 30
    radius: Theme.corner(height)
    color: on ? Qt.alpha(Theme.accent, 0.3) : (area.containsMouse ? Theme.line : "transparent")

    Text {
        x: 10
        width: parent.width - 20 - right.width
        anchors.verticalCenter: parent.verticalCenter
        text: line.label
        textFormat: Text.PlainText
        elide: Text.ElideRight
        maximumLineCount: 1
        color: line.colour
        font.pixelSize: 12
    }
    Text {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: line.detail
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: line.clicked()
    }
}
