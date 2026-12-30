// A small switch: one pill for each choice, the chosen one filled.
import QtQuick

Rectangle {
    id: seg
    property var model: []
    property int current: 0
    signal picked(int index)

    width: row.width + 4
    height: 26
    radius: Theme.corner(height)
    color: "transparent"
    border.width: 1
    border.color: Qt.alpha(Theme.text, 0.25)
    Row {
        id: row
        anchors.centerIn: parent
        Repeater {
            model: seg.model
            Rectangle {
                id: pill
                required property string modelData
                required property int index
                readonly property bool on: index === seg.current
                width: label.width + 16
                height: seg.height - 4
                radius: Theme.corner(height)
                color: on ? Qt.alpha(Theme.accent, 0.28) : area.containsMouse ? Qt.alpha(Theme.accent, 0.12) : "transparent"
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: pill.modelData
                    color: pill.on ? Theme.accent : Theme.text
                    font.pixelSize: 11
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: seg.picked(pill.index) }
            }
        }
    }
}
