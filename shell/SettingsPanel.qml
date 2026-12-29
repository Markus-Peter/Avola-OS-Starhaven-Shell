// The first Avola settings. Names as in the Avola menu on KDE.
import QtQuick

Popup {
    id: panel
    cardWidth: 340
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
            title: "Dock position"
            note: "The top bar follows it too"
            options: [["float", "Floating", true], ["attach", "On the edge", true]]
            value: Settings.position
            onChosen: v => Settings.position = v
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
