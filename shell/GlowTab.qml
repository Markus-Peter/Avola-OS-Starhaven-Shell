import QtQuick

Column {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 14
    function named(value) { return value === 0 ? "Flat" : value < 0 ? "Shadow " + -value : "Halo " + value; }
    width: parent.width

    Choice {
        title: "Move together"
        note: "One slider moves all three. Left of the middle is a shadow, right of it a halo."
        options: [[true, "On", true], [false, "Off", true]]
        value: Settings.haloTogether
        onChosen: v => Settings.haloTogether = v
    }
    Slider {
        title: Settings.bottom ? "Bars" : "Top bar"
        from: -100
        shown: tab.named(value)
        value: Settings.haloBar
        onMoved: v => Settings.setHalo("bar", v)
    }
    Slider {
        title: Settings.bottom ? "Side panels" : "Dock and side panels"
        from: -100
        shown: tab.named(value)
        value: Settings.haloSide
        onMoved: v => Settings.setHalo("side", v)
    }
    Slider {
        title: "Windows"
        from: -100
        shown: tab.named(value)
        value: Settings.haloWindow
        onMoved: v => Settings.setHalo("window", v)
    }
    Slider {
        title: "Intensity"
        from: 5
        value: Settings.haloReach
        shown: (value * 0.075).toFixed(1) + " mm (" + Theme.reach + " px)"
        onMoved: v => Settings.haloReach = v
    }
    Choice {
        title: "Halo or shadow on windows"
        note: "A halo around the window in use instead of the coloured line, or a shadow behind every window"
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
