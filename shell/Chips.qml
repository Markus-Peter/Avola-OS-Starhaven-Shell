// A wrapping row of buttons.
import QtQuick

Flow {
    id: chips
    property var options            // [value, label, on]
    signal chosen(var value)

    spacing: 6

    Repeater {
        model: chips.options
        Rectangle {
            id: chip
            required property var modelData
            width: label.width + 20
            height: 26
            radius: Theme.corner(height)
            color: modelData[2] ? Theme.accent : Theme.field
            Text {
                id: label
                anchors.centerIn: parent
                text: chip.modelData[1]
                color: chip.modelData[2] ? Theme.accentText : Theme.text
                font.pixelSize: 12
            }
            MouseArea {
                anchors.fill: parent
                onClicked: chips.chosen(chip.modelData[0])
            }
        }
    }
}
