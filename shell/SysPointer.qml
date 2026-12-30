import QtQuick

Column {
    signal say(string text)
    spacing: 14

    Slider { title: "Mouse speed"; value: Settings.mouseSpeed; onMoved: v => Settings.mouseSpeed = v }
    Choice {
        title: "Mouse wheel"
        options: [[false, "Normal", true], [true, "Turned around", true]]
        value: Settings.mouseNatural
        onChosen: v => Settings.mouseNatural = v
    }
    Slider { title: "Touchpad speed"; value: Settings.touchSpeed; onMoved: v => Settings.touchSpeed = v }
    Choice {
        title: "Scrolling on the touchpad"
        options: [[false, "Normal", true], [true, "Like a phone", true]]
        value: Settings.touchNatural
        onChosen: v => Settings.touchNatural = v
    }
    Choice {
        title: "Tap to click"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.touchTap
        onChosen: v => Settings.touchTap = v
    }
    Choice {
        title: "Touchpad off while typing"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.touchTyping
        onChosen: v => Settings.touchTyping = v
    }
}
