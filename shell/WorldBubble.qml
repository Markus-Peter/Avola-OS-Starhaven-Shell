// A round bubble: city, time and difference. Your own place in the partner colour.
import QtQuick

Item {
    id: bub
    required property var group         // { time, note, here, members }
    required property var pal
    property bool editing: false
    property real r: 30
    signal remove(int index)
    readonly property color tone: group.here ? pal.own : pal.ink
    width: r * 2
    height: r * 2

    // Glow: light around your place.
    Repeater {
        model: bub.pal.glow && bub.group.here ? 6 : 0
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: bub.width + (index + 1) * bub.r * 0.12
            height: width
            radius: width / 2
            color: Qt.alpha(bub.pal.own, 0.045)
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: bub.pal.bubble
        border.width: bub.group.here ? 2 : 1
        border.color: bub.group.here ? bub.pal.own : bub.pal.bubbleRing
    }
    component Words: Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: bub.tone
    }
    Column {
        anchors.centerIn: parent
        width: bub.width * 0.88
        Repeater {
            model: bub.group.members.slice(0, 2)
            Words {
                required property var modelData
                required property int index
                text: modelData.name + (index === 1 && bub.group.members.length > 2 ? " +" + (bub.group.members.length - 2) : "")
                font.pixelSize: Math.max(8, bub.r * 0.27)
            }
        }
        Words { text: bub.group.time; font.bold: true; font.pixelSize: Math.max(10, bub.r * 0.38) }
        Words { text: bub.group.note; opacity: bub.group.here ? 1 : 0.6; font.pixelSize: Math.max(7, bub.r * 0.23) }
    }
    RoundButton {
        visible: bub.editing
        width: Math.max(18, bub.r * 0.5)
        height: width
        x: bub.width * 0.85 - width / 2
        y: bub.height * 0.15 - height / 2
        on: true
        icon: "cross"
        colour: Theme.warning
        onClicked: bub.remove(bub.group.members[0].index)
    }
}
