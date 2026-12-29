import QtQuick

Applet {
    id: weather
    required property var shell
    required property var barScreen
    spacing: 4

    Icon { width: 18; height: 18; name: Weather.icon; colour: Theme.accent }
    Text {
        text: Weather.known ? Weather.temperature + "\u00b0" : "\u2013"
        color: Theme.barText
        font.pixelSize: weather.vertical ? 11 : 12
    }
}
