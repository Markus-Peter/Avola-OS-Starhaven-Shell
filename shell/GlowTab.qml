import QtQuick

Column {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 14
    function named(value) { return value === 0 ? L.t("Flat") : value < 0 ? L.t("Shadow %1", -value) : L.t("Halo %1", value); }
    width: parent.width

    Choice {
        title: L.t("Move together")
        note: L.t("One slider moves all three. Left of the middle is a shadow, right of it a halo.")
        options: [[true, L.t("On"), true], [false, L.t("Off"), true]]
        value: Settings.haloTogether
        onChosen: v => Settings.haloTogether = v
    }
    Slider {
        title: Settings.bottom ? L.t("Bars") : L.t("Top bar")
        from: -100
        shown: tab.named(value)
        value: Settings.haloBar
        onMoved: v => Settings.setHalo("bar", v)
    }
    Slider {
        title: Settings.bottom ? L.t("Side panels") : L.t("Dock and side panels")
        from: -100
        shown: tab.named(value)
        value: Settings.haloSide
        onMoved: v => Settings.setHalo("side", v)
    }
    Slider {
        title: L.t("Windows")
        from: -100
        shown: tab.named(value)
        value: Settings.haloWindow
        onMoved: v => Settings.setHalo("window", v)
    }
    Slider {
        title: L.t("Intensity")
        from: 5
        value: Settings.haloReach
        shown: (value * 0.075).toFixed(1) + " mm (" + Theme.reach + " px)"
        onMoved: v => Settings.haloReach = v
    }
    Choice {
        title: L.t("Halo or shadow on windows")
        note: L.t("A halo around the window in use instead of the coloured line, or a shadow behind every window")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.windowHalo
        onChosen: v => Settings.windowHalo = v
    }
    Slider {
        title: L.t("Window borders")
        from: 0
        to: 6
        step: 1
        value: Settings.border
        shown: [L.t("None"), L.t("Tiny"), L.t("Normal"), L.t("Large"), L.t("Very large"), L.t("Huge"), L.t("Very huge")][value] ?? ""
        onMoved: v => Settings.border = v
    }
    Choice {
        title: L.t("Windows")
        note: L.t("Side by side by themselves, or all floating")
        options: [[true, L.t("Tiling"), true], [false, L.t("Floating"), true]]
        value: Settings.tiling
        onChosen: v => Settings.tiling = v
    }
    Choice {
        title: L.t("Title bars")
        note: L.t("Close, maximize, minimize and float buttons on every window. Programs with a bar of their own, such as Files, then show two.")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.titleBars
        onChosen: v => Settings.titleBars = v
    }
    Choice {
        title: L.t("Animations")
        options: [[true, L.t("On"), true], [false, L.t("Off"), true]]
        value: Settings.animations
        onChosen: v => Settings.animations = v
    }
}
