// One row of the settings panel: a name and its choices.
import QtQuick

Column {
    id: row
    property string title
    property string note
    property var options          // [value, label, usable]
    property var value
    signal chosen(var value)

    width: parent.width
    spacing: 5

    Text { text: row.title; color: Theme.text; font.pixelSize: 13; font.bold: true }
    Text {
        visible: row.note !== ""
        width: row.width
        wrapMode: Text.WordWrap
        text: row.note
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    Flow {
        width: row.width
        spacing: 6
        Repeater {
            model: row.options
            Rectangle {
                id: option
                required property var modelData
                readonly property bool on: row.value === modelData[0]
                width: label.width + 22
                height: 28
                radius: Theme.corner(height)
                color: on ? Theme.accent : Theme.field
                opacity: modelData[2] ? 1 : 0.35
                Text {
                    id: label
                    anchors.centerIn: parent
                    text: option.modelData[1]
                    color: option.on ? Theme.accentText : Theme.text
                    font.pixelSize: 12
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: option.modelData[2]
                    onClicked: row.chosen(option.modelData[0])
                }
            }
        }
    }
}
