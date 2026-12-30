// Names and values in two columns, some with a short bar.
import QtQuick

Column {
    id: list
    property string title: ""
    property var rows: []               // [name, value as text, share of the bar 0 to 1 or -1]
    width: parent?.width ?? 0
    spacing: 4

    Text { visible: list.title !== ""; text: list.title; color: Theme.text; font.pixelSize: 11; font.bold: true }
    Grid {
        id: grid
        columns: 2
        columnSpacing: 18
        rowSpacing: 3
        Repeater {
            model: list.rows.length
            Item {
                id: row
                required property int index
                readonly property var entry: list.rows[index] ?? ["", "", -1]
                width: (list.width - grid.columnSpacing) / 2
                height: 16
                Text {
                    width: parent.width - amount.width - 8 - (bar.visible ? bar.width + 8 : 0)
                    text: row.entry[0]
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    opacity: 0.75
                    font.pixelSize: 11
                }
                Rectangle {
                    id: bar
                    visible: row.entry[2] >= 0
                    anchors { right: amount.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: 50
                    height: 5
                    radius: Theme.corner(height)
                    color: Qt.alpha(Theme.text, 0.12)
                    Rectangle { width: parent.width * Math.max(0, Math.min(1, row.entry[2])); height: parent.height; radius: parent.radius; color: Theme.accent }
                }
                Text {
                    id: amount
                    anchors.right: parent.right
                    text: row.entry[1]
                    color: Theme.text
                    font.pixelSize: 11
                    font.features: ({ "tnum": 1 })
                }
            }
        }
    }
}
