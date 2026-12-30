import QtQuick

Column {
    signal say(string text)
    spacing: 14

    Choice {
        title: "Night light"
        note: "Warmer colours in the evening."
        options: [["off", "Off", true], ["sun", "Sunset to sunrise", true], ["own", "Own times", true], ["always", "Always", true]]
        value: Settings.night
        onChosen: v => Settings.night = v
    }
    Text {
        visible: Settings.night === "sun"
        width: parent.width
        wrapMode: Text.WordWrap
        text: "Today from " + Night.clockText(Night.sun[1]) + " to " + Night.clockText(Night.sun[0]) + " in " + Settings.city[0]
            + ". The place is the one of the weather (tab Bars)."
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    Slider {
        visible: Settings.night === "own"
        title: "From"
        to: 1425; step: 15
        value: Settings.nightFrom
        shown: Night.clockText(value)
        onMoved: v => Settings.nightFrom = v
    }
    Slider {
        visible: Settings.night === "own"
        title: "To"
        to: 1425; step: 15
        value: Settings.nightTo
        shown: Night.clockText(value)
        onMoved: v => Settings.nightTo = v
    }
    Slider { title: "Warmth"; from: 5; value: Settings.nightWarmth; onMoved: v => Settings.nightWarmth = v }
}
