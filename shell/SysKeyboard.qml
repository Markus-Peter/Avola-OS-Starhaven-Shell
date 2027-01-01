import QtQuick

Column {
    id: part
    signal say(string text)
    spacing: 14

    property var all: []
    property string choosing: ""        // "first" or "second": which one the list sets
    readonly property string first: Settings.kbLayout || Settings.kbSystem
    readonly property var usual: [["de", L.t("German")], ["at", L.t("German (Austria)")], ["us", L.t("English (US)")]]
    readonly property var found: {
        const wanted = search.text.trim().toLowerCase();
        return choosing === "" ? [] : all.filter(k => k[1].toLowerCase().includes(wanted)).slice(0, 8);
    }

    Component.onCompleted: System.ask(["keyboards"], r => all = r)

    function name(code) { return all.find(k => k[0] === code)?.[1] ?? usual.find(k => k[0] === code)?.[1] ?? code; }
    function options(value, none) {
        const list = (none ? [["", L.t("None"), true]] : []).concat(usual.map(k => [k[0], k[1], true]));
        if (value !== "" && !usual.some(k => k[0] === value))
            list.push([value, name(value), true]);
        return list.concat([["more", L.t("More\u2026"), true]]);
    }
    function choose(which, code) {
        if (code === "more") {
            choosing = choosing === which ? "" : which;
            return;
        }
        if (which === "first")
            Settings.kbLayout = code;
        else
            Settings.kbSecond = code === first ? "" : code;
        choosing = "";
        search.text = "";
        say(L.t("Keyboard") + ": " + name(first) + (Settings.kbSecond ? " + " + name(Settings.kbSecond) : ""));
    }

    Choice { title: L.t("Keyboard layout"); options: part.options(part.first, false); value: part.first; onChosen: v => part.choose("first", v) }
    Choice {
        title: L.t("Second layout")
        note: L.t("Alt+Shift switches between the two.")
        options: part.options(Settings.kbSecond, true)
        value: Settings.kbSecond
        onChosen: v => part.choose("second", v)
    }
    Column {
        visible: part.choosing !== ""
        width: parent.width
        spacing: 4
        Field { id: search; width: parent.width; hint: part.choosing === "first" ? L.t("Search a layout") : L.t("Search the second layout") }
        Repeater {
            model: part.found
            Line {
                required property var modelData
                label: modelData[1]
                onClicked: part.choose(part.choosing, modelData[0])
            }
        }
    }
    Slider {
        visible: KeyLight.here
        title: L.t("Keyboard light")
        from: 0; to: Math.max(1, KeyLight.most); step: 1
        value: Math.max(0, KeyLight.level)
        shown: value === 0 ? L.t("off") : L.t("%1 of %2", value, KeyLight.most)
        onMoved: v => KeyLight.set(v)
    }
    Slider {
        title: L.t("Repeat speed of a held key")
        from: 10; to: 60; step: 5
        value: Settings.kbRate
        shown: L.t("%1 per second", value)
        onMoved: v => Settings.kbRate = v
    }
    Slider {
        title: L.t("Wait before it repeats")
        from: 200; to: 1000; step: 50
        value: Settings.kbDelay
        shown: value + " ms"
        onMoved: v => Settings.kbDelay = v
    }
    PushButton {
        text: L.t("Use this layout on the login screen too")
        onClicked: System.admin(["keyboard", part.first], "", (ok, why) => part.say(ok ? L.t("The login screen uses this keyboard from the next start: %1", part.name(part.first)) : why))
    }
}
