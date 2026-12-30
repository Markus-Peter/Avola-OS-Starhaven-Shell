// Super+K: the shortcuts.
import QtQuick

Popup {
    centred: true
    cardWidth: 620
    cardHeight: rows.implicitHeight + 28

    Column {
        id: rows
        width: parent.width
        spacing: 10

        Text { text: "Shortcuts (Super is the Windows key)"; color: Theme.text; font.pixelSize: 14; font.bold: true }
        Grid {
            columns: 2
            columnSpacing: 16
            rowSpacing: 4
            Repeater {
                model: [
                    ["Super+Space", "search apps"], ["Super+Alt+Space", "Avola menu"], ["Super+Return", "terminal"],
                    ["Super+E", "files"], ["Super+W / Q", "close window"],
                    ["Super+M", "minimize to the dock"], ["Super+F", "full screen"],
                    ["Super+T", "floating or tiled"], ["Super+J", "split side by side / stacked"],
                    ["Super+arrows", "move focus"], ["Super+Shift+arrows", "swap windows"],
                    ["Super+1…4", "go to workspace"], ["Super+Shift+1…4", "move window there"],
                    ["Super+Tab", "next workspace"], ["Alt+Tab", "next window"],
                    ["Super+S", "scratchpad"], ["Super+Alt+S", "move to scratchpad"],
                    ["Super+Ctrl+V", "clipboard history"], ["Super+Escape", "power menu"],
                    ["Super+Ctrl+L", "lock"], ["Super+A", "dictate: once to start, once to stop"], ["Super+K", "this list"],
                    ["Print", "screenshot of an area"], ["Shift+Print", "screenshot of the screen"],
                    ["Strg+C / Strg+V", "copy and paste"], ["Super+mouse", "move or resize a window"]
                ]
                Row {
                    required property var modelData
                    width: (rows.width - 16) / 2
                    Text { width: 130; text: parent.modelData[0]; color: Theme.accent; font.pixelSize: 12 }
                    Text { text: parent.modelData[1]; color: Theme.text; font.pixelSize: 12 }
                }
            }
        }
    }
}
