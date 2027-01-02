// An upright battery that shows how full it is; a lightning in it while it charges.
import QtQuick

Item {
    id: icon
    property real level: 1
    property bool low: false
    property bool charging: false
    readonly property color colour: low ? Theme.warning : Theme.accent
    readonly property real unit: width / 24
    Icon { anchors.fill: parent; name: "battery"; colour: icon.colour }
    Rectangle {
        readonly property real full: 13.4 * icon.unit
        x: 8.4 * icon.unit
        y: 6.3 * icon.unit + full - height
        width: 7.2 * icon.unit
        height: full * Math.max(0.1, Math.min(1, icon.level))
        radius: icon.unit
        color: Qt.alpha(icon.colour, icon.charging ? 0.4 : 0.9)
    }
    Icon { anchors.fill: parent; visible: icon.charging; name: "bolt"; colour: Theme.barText }
}
