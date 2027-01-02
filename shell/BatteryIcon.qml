// An upright battery that shows how full it is, with a lightning in it while it charges.
// Its colour tells the power mode: green with a leaf saves, orange with a bolt is full speed.
import QtQuick

Item {
    id: icon
    property real level: 1
    property bool low: false
    property bool charging: false
    property string mode: ""            // "save", "fast" or "": balanced
    readonly property color colour: low ? Theme.empty : mode === "save" ? Theme.saving : mode === "fast" ? Theme.fast : Theme.accent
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
    // The sign of the mode, at the foot of the battery.
    Rectangle {
        visible: icon.mode !== ""
        x: 13 * icon.unit
        y: 11.5 * icon.unit
        width: 12.5 * icon.unit
        height: width
        radius: width / 2
        color: Theme.solidBar
        Icon {
            anchors.centerIn: parent
            width: parent.width * (icon.mode === "fast" ? 1.25 : 0.8)
            height: width
            name: icon.mode === "fast" ? "bolt" : "leaf"
            colour: icon.mode === "fast" ? Theme.fast : Theme.saving
        }
    }
}
