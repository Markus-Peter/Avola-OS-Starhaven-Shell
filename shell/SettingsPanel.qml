// The first Avola settings. Names as in the Avola menu on KDE.
import QtQuick

Popup {
    id: panel
    cardWidth: 740
    cardHeight: Math.max(rows.implicitHeight, more.implicitHeight) + 28

    Column {
        id: rows
        width: (parent.width - 24) / 2
        spacing: 14

        Choice {
            title: "Top bar"
            note: "When the top bar is visible"
            options: [["always", "Always", true], ["covered", "Hide if covered", false], ["hidden", "Hidden", true]]
            value: Settings.topBar
            onChosen: v => Settings.topBar = v
        }
        Choice {
            title: "Dock"
            note: "When the dock is visible"
            options: [["always", "Always", true], ["covered", "Hide if covered", true], ["hidden", "Hidden", true]]
            value: Settings.dock
            onChosen: v => Settings.dock = v
        }
        Choice {
            title: "Dock position"
            note: "The top bar follows it too"
            options: [["float", "Floating", true], ["attach", "On the edge", true]]
            value: Settings.position
            onChosen: v => Settings.position = v
        }
        Choice {
            title: "Bar text"
            note: "Clock, numbers and the ring of the Avola mark"
            options: [["theme", "Theme", true], ["partner", "Partner", true]]
            value: Settings.barText
            onChosen: v => Settings.barText = v
        }
        // Steps through the colours that go with the accent.
        Row {
            visible: Settings.barText === "partner"
            spacing: 10
            function step(by) {
                Settings.partner = (Settings.partner + by + Theme.partners.length) % Theme.partners.length;
            }
            Text {
                text: "\u25c0"; color: Theme.text; font.pixelSize: 14
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: parent.parent.step(-1) }
            }
            Rectangle { width: 16; height: 16; radius: Theme.corner(16); color: Theme.partnerColor }
            Text {
                text: "\u25b6"; color: Theme.text; font.pixelSize: 14
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: parent.parent.step(1) }
            }
            Text {
                text: Theme.partner[0] + "  " + (Settings.partner + 1) + "/" + Theme.partners.length
                color: Theme.text; font.pixelSize: 12
            }
        }
        Slider {
            title: "Roundness"
            value: Settings.roundness
            onMoved: v => Settings.roundness = v
        }
        Choice {
            title: "Window halo"
            note: "A glow around the active window instead of the red line"
            options: [[false, "Off", true], [true, "On", true]]
            value: Settings.windowHalo
            onChosen: v => Settings.windowHalo = v
        }
    }

    Column {
        id: more
        x: rows.width + 24
        width: rows.width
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
            title: "Caffeine"
            note: "Keeps the screen on: no lock, no sleep"
            options: [[false, "Off", true], [true, "On", true]]
            value: Caffeine.on
            onChosen: v => { if (v !== Caffeine.on) Caffeine.toggle(); }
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
