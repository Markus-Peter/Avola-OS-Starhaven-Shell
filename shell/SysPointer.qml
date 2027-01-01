import QtQuick

Column {
    signal say(string text)
    spacing: 14

    Slider { title: L.t("Mouse speed"); value: Settings.mouseSpeed; onMoved: v => Settings.mouseSpeed = v }
    Choice {
        title: L.t("Mouse wheel")
        options: [[false, L.t("Normal"), true], [true, L.t("Turned around"), true]]
        value: Settings.mouseNatural
        onChosen: v => Settings.mouseNatural = v
    }
    Slider { title: L.t("Touchpad speed"); value: Settings.touchSpeed; onMoved: v => Settings.touchSpeed = v }
    Choice {
        title: L.t("Scrolling on the touchpad")
        options: [[false, L.t("Normal"), true], [true, L.t("Like a phone"), true]]
        value: Settings.touchNatural
        onChosen: v => Settings.touchNatural = v
    }
    Choice {
        title: L.t("Tap to click")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.touchTap
        onChosen: v => Settings.touchTap = v
    }
    Choice {
        title: L.t("Touchpad off while typing")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.touchTyping
        onChosen: v => Settings.touchTyping = v
    }
}
