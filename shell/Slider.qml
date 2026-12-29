// A row with a slider, 0 to 100 in steps of 5 unless said otherwise.
import QtQuick

Column {
    id: row
    property string title
    property int value
    property int from: 0
    property int to: 100
    property int step: 5
    property string shown: value + " %"
    readonly property real share: Math.max(0, Math.min(1, (value - from) / (to - from)))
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
                width: parent.width * row.share
                height: parent.height
                radius: parent.radius
                color: Theme.accent
            }
        }
        Rectangle {
            x: (parent.width - width) * row.share
            width: 18
            height: 18
            radius: Theme.corner(height)
            color: Theme.text
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            function set(x) {
                const raw = row.from + Math.max(0, Math.min(1, x / width)) * (row.to - row.from);
                const next = row.from + Math.round((raw - row.from) / row.step) * row.step;
                if (next !== row.value)
                    row.moved(next);
            }
            onPressed: mouse => set(mouse.x)
            onPositionChanged: mouse => set(mouse.x)
        }
    }
}
