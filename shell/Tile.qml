// One tile of a big card: a title and what is in it.
import QtQuick

Rectangle {
    id: tile
    property string title: ""
    default property alias content: inner.data

    radius: Theme.corner(24)
    color: Qt.alpha(Theme.text, 0.05)
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.25)

    Text {
        x: 12
        y: 9
        visible: tile.title !== ""
        text: tile.title
        color: Theme.text
        opacity: 0.7
        font.pixelSize: 13
        font.bold: true
    }
    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: 12
        anchors.topMargin: tile.title === "" ? 12 : 34
    }
}
