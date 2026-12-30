// A battery that shows how full it is.
import QtQuick

Item {
    id: icon
    property real level: 1
    property bool low: false
    property bool charging: false
    width: 18
    height: 18
    Icon { anchors.fill: parent; name: "battery" }
    Rectangle {
        x: icon.width * 5 / 24
        y: icon.height * 10 / 24
        width: icon.width * 11 / 24 * Math.max(0.08, Math.min(1, icon.level))
        height: icon.height * 4 / 24
        radius: 1
        color: icon.low ? Theme.warning : Theme.barText
    }
    Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -1.5
        visible: icon.charging
        text: "\u26a1"
        color: Theme.text
        style: Text.Outline
        styleColor: Theme.card
        font.pixelSize: 11
    }
}
