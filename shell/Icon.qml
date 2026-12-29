// A white picture painted in one colour.
import QtQuick
import QtQuick.Effects

Item {
    id: icon
    property string name
    property color colour: Theme.accent

    Image {
        id: picture
        anchors.fill: parent
        source: icon.name === "" ? "" : Qt.resolvedUrl("icons/" + icon.name + ".svg")
        sourceSize: Qt.size(width * 2, height * 2)
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: picture
        colorization: 1
        colorizationColor: icon.colour
    }
}
