import QtQuick

Column {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 14
    width: parent.width

    Choice {
        title: "Move together"
        note: "One slider moves all three"
        options: [[true, "On", true], [false, "Off", true]]
        value: Settings.haloTogether
        onChosen: v => Settings.haloTogether = v
    }
    Slider {
        title: "Halo of the top bar"
        value: Settings.haloBar
        onMoved: v => Settings.setHalo("bar", v)
    }
    Slider {
        title: "Halo of the dock and side panels"
        value: Settings.haloSide
        onMoved: v => Settings.setHalo("side", v)
    }
    Slider {
        title: "Halo of the active window"
        value: Settings.haloWindow
        onMoved: v => Settings.setHalo("window", v)
    }
    Choice {
        title: "Window halo"
        note: "A glow around the active window instead of the red line"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.windowHalo
        onChosen: v => Settings.windowHalo = v
    }
    Slider {
        title: "Window borders"
        from: 0
        to: 6
        step: 1
        value: Settings.border
        shown: ["None", "Tiny", "Normal", "Large", "Very large", "Huge", "Very huge"][value] ?? ""
        onMoved: v => Settings.border = v
    }
    Choice {
        title: "Windows"
        note: "Side by side by themselves, or all floating"
        options: [[true, "Tiling", true], [false, "Floating", true]]
        value: Settings.tiling
        onChosen: v => Settings.tiling = v
    }
    Choice {
        title: "Title bars"
        note: "Close, maximize, minimize and float buttons on every window. Programs with a bar of their own, such as Files, then show two."
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.titleBars
        onChosen: v => Settings.titleBars = v
    }
    Choice {
        title: "Animations"
        options: [[true, "On", true], [false, "Off", true]]
        value: Settings.animations
        onChosen: v => Settings.animations = v
    }
}
