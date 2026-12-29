// The first Avola settings. Names as in the Avola menu on KDE.
import QtQuick

Popup {
    id: panel
    cardWidth: 360
    cardHeight: rows.implicitHeight + 28

    Column {
        id: rows
        width: parent.width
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
}
