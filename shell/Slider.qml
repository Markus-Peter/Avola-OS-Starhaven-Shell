// A row with a slider from 0 to 100, in steps of 5.
import QtQuick

Column {
    id: row
    property string title
    property int value
    property string shown: value + " %"
    signal moved(int value)

    width: parent.width
    spacing: 5

    Text { text: row.title + "  " + row.shown; color: Theme.text; font.pixelSize: 13; font.bold: true }
    Item {
        width: parent.width
        height: 18
        Rectangle {
            width: parent.width
            height: 6
            anchors.verticalCenter: parent.verticalCenter
            radius: Theme.corner(height)
            color: Theme.field
            Rectangle {
                width: parent.width * row.value / 100
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }
        Rectangle {
            x: (parent.width - width) * row.value / 100
            width: 18
            height: 18
            radius: Theme.corner(height)
            color: Theme.text
        }
        MouseArea {
            anchors.fill: parent
            function set(x) { row.moved(Math.round(Math.max(0, Math.min(1, x / width)) * 20) * 5); }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => set(mouse.x)
        }
    }
}
