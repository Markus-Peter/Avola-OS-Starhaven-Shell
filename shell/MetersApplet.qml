import QtQuick

Applet {
    id: meters
    spacing: meters.vertical ? 4 : 8

    component Meter: Column {
        property string name
        property string value
        property bool small: false
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.name; color: Theme.accent; font.pixelSize: 8 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: parent.value
            color: Theme.barText
            font.pixelSize: parent.small ? 9 : 11
            font.features: ({ "tnum": 1 })
        }
    }

    Meter { small: meters.vertical; name: "CPU"; value: Meters.cpu + "%" }
    Meter { small: meters.vertical; visible: Meters.gpu >= 0; name: "GPU"; value: Meters.gpu + "%" }
    Meter { small: meters.vertical; name: "RAM"; value: Meters.memory + "%" }
    Meter { small: meters.vertical; visible: Meters.temperature >= 0; name: "TEMP"; value: Meters.temperature + "\u00b0" }
    Meter { small: meters.vertical; name: "\u2193"; value: Meters.rate(Meters.down) }
    Meter { small: meters.vertical; name: "\u2191"; value: Meters.rate(Meters.up) }
}
