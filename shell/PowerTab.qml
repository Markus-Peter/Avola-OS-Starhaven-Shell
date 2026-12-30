import QtQuick

Row {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 24
    width: parent.width

    function setTime(index, minutes) {
        const times = Settings.caffeineTimes.slice();
        times[index] = minutes;
        Settings.caffeineTimes = times;
    }

    Column {
        width: (tab.width - 24) / 2
        spacing: 14

        Choice {
            title: "Lock the screen"
            note: "After this long without input"
            options: [[0, "Never", true], [5, "5 min", true], [10, "10 min", true], [30, "30 min", true]]
            value: Settings.lockAfter
            onChosen: v => Settings.lockAfter = v
        }
        Choice {
            title: "Sleep"
            note: "After this long without input"
            options: [[0, "Never", true], [15, "15 min", true], [30, "30 min", true], [60, "1 h", true]]
            value: Settings.sleepAfter
            onChosen: v => Settings.sleepAfter = v
        }
        Choice {
            title: "With Caffeine on, rest the screen"
            note: Caffeine.on ? "No password to come back: move the mouse"
                : "Caffeine is OFF now, so this does nothing yet.\nSwitch Caffeine on (the cup)."
            options: [["on", "Never", true], ["off", "Screen off", true], ["saver", "Screensaver", true]]
            value: Settings.caffeineScreen
            onChosen: v => Settings.caffeineScreen = v
        }
        Slider {
            visible: Settings.caffeineScreen !== "on"
            title: "After"
            from: 1
            to: 60
            step: 1
            value: Settings.caffeineAfter
            shown: value + " min"
            onMoved: v => Settings.caffeineAfter = v
        }
        Line {
            visible: Settings.caffeineScreen !== "on"
            label: "Try it now"
            detail: "Move the mouse to come back"
            // A moment, so the click itself does not end it.
            onClicked: tryNow.restart()
        }
        Timer { id: tryNow; interval: 700; onTriggered: tab.shell.rest(Settings.caffeineScreen) }
    }

    Column {
        width: (tab.width - 24) / 2
        spacing: 14

        Choice {
            title: "Caffeine"
            note: Caffeine.on && Caffeine.until > 0
                ? "On until " + Qt.formatDateTime(new Date(Caffeine.until * 1000), Settings.timeFormat) : "Keeps the computer awake: no lock, no sleep"
            options: [[false, "Off", true], [true, "On", true]]
            value: Caffeine.on
            onChosen: v => { if (v !== Caffeine.on) Caffeine.toggle(); }
        }
        Text { text: "Its three times (right click on the cup)"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Repeater {
            model: 3
            Slider {
                required property int index
                title: "Time " + (index + 1)
                from: 15
                to: 720
                step: 15
                value: Settings.caffeineTimes[index]
                shown: Caffeine.lasting(value)
                onMoved: v => tab.setTime(index, v)
            }
        }
        Choice {
            title: "Speakers awake"
            note: "While Caffeine is on, a tone nobody hears every 3 minutes,\nso Bluetooth speakers stay on. Speakers with a battery\nrun down faster."
            options: [[false, "Off", true], [true, "On", true]]
            value: Caffeine.speakers
            onChosen: v => Caffeine.setSpeakers(v)
        }
        Choice {
            visible: Caffeine.speakers
            title: "Strength of the tone"
            note: "If you hear it, softer. If the speaker sleeps, stronger."
            options: [[1, "1", true], [2, "2", true], [3, "3", true], [4, "4", true], [5, "5", true]]
            value: Caffeine.level
            onChosen: v => Caffeine.setLevel(v)
        }
        Line {
            visible: Caffeine.speakers
            label: "Play the tone once"
            detail: Caffeine.note
            onClicked: Caffeine.play()
        }
    }
}
