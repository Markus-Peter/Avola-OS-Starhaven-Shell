import QtQuick

Column {
    signal say(string text)
    spacing: 14

    Choice {
        title: L.t("Night light")
        note: L.t("Warmer colours in the evening.")
        options: [["off", L.t("Off"), true], ["sun", L.t("Sunset to sunrise"), true], ["own", L.t("Own times"), true], ["always", L.t("Always"), true]]
        value: Settings.night
        onChosen: v => Settings.night = v
    }
    Text {
        visible: Settings.night === "sun"
        width: parent.width
        wrapMode: Text.WordWrap
        text: L.t("Today from %1 to %2 in %3. The place is the one of the weather (tab Bars).", Night.clockText(Night.sun[1]), Night.clockText(Night.sun[0]), Settings.city[0])
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    Slider {
        visible: Settings.night === "own"
        title: L.t("From")
        to: 1425; step: 15
        value: Settings.nightFrom
        shown: Night.clockText(value)
        onMoved: v => Settings.nightFrom = v
    }
    Slider {
        visible: Settings.night === "own"
        title: L.t("To")
        to: 1425; step: 15
        value: Settings.nightTo
        shown: Night.clockText(value)
        onMoved: v => Settings.nightTo = v
    }
    Slider { title: L.t("Warmth"); from: 5; value: Settings.nightWarmth; onMoved: v => Settings.nightWarmth = v }
}
