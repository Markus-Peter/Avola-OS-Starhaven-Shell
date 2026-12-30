// The small version of PULSE in the bar. A click opens the big one.
import QtQuick

Applet {
    id: meters
    required property var shell
    required property var barScreen
    spacing: vertical ? 4 : 8

    TapHandler { onTapped: meters.shell.toggle("pulse", meters.barScreen) }

    // Each column keeps its width, so the clock beside it stays still.
    component Meter: Column {
        id: meter
        property string name
        property string value
        property string widest: "100%"
        TextMetrics { id: most; text: meter.widest; font: number.font }
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: meter.name; color: Theme.accent; font.pixelSize: 8 }
        Text {
            id: number
            width: Math.ceil(most.advanceWidth)
            horizontalAlignment: Text.AlignHCenter
            text: meter.value
            color: Theme.barText
            font.pixelSize: meters.vertical ? 9 : 11
            font.features: ({ "tnum": 1 })
        }
    }

    PulseMark { width: 20; height: 20 }
    Meter { name: "CPU"; value: Meters.cpu + "%" }
    Meter { visible: Meters.gpu >= 0; name: "GPU"; value: Meters.gpu + "%" }
    Meter { name: "RAM"; value: Meters.memory + "%" }
    Meter { visible: Meters.temperature >= 0; name: "CPU\u00b0"; value: Meters.temperature + "\u00b0"; widest: "100\u00b0" }
    Meter { visible: Meters.gpuTemperature >= 0; name: "GPU\u00b0"; value: Meters.gpuTemperature + "\u00b0"; widest: "100\u00b0" }
    Meter { name: "\u2193"; value: Meters.rate(Meters.down); widest: "9999K" }
    Meter { name: "\u2191"; value: Meters.rate(Meters.up); widest: "9999K" }
}
