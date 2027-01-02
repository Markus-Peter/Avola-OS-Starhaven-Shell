// Super+K: the shortcuts.
import QtQuick

Popup {
    centred: true
    cardWidth: 820
    cardHeight: rows.implicitHeight + 28

    Column {
        id: rows
        width: parent.width
        spacing: 10

        Text { text: L.t("Shortcuts (Super is the Windows key)"); color: Theme.text; font.pixelSize: 14; font.bold: true }
        Grid {
            columns: 2
            columnSpacing: 16
            rowSpacing: 4
            Repeater {
                model: [
                    [L.t("Super+Space"), L.t("search apps")], [L.t("Super+Alt+Space"), L.t("Avola menu")], [L.t("Super+Return"), L.t("terminal")],
                    [L.t("Super+E"), L.t("files")], [L.t("Super+W"), L.t("close window")],
                    [L.t("Super+Q"), L.t("minimize to the dock")], [L.t("Super+F"), L.t("full screen")],
                    [L.t("Super+T"), L.t("floating or tiled")], [L.t("Super+J"), L.t("split side by side / stacked")],
                    [L.t("Super+arrows"), L.t("move focus")], [L.t("Super+Shift+arrows"), L.t("swap windows")],
                    [L.t("Super+1…9, 0"), L.t("go to workspace")], [L.t("Super+Shift+1…9, 0"), L.t("move window there")],
                    [L.t("Super+Tab"), L.t("next workspace")], [L.t("Alt+Tab"), L.t("next window")],
                    [L.t("Super+S"), L.t("scratchpad")], [L.t("Super+Alt+S"), L.t("move to scratchpad")],
                    [L.t("Super+Ctrl+V"), L.t("clipboard history")], [L.t("Super+Escape"), L.t("power menu")],
                    [L.t("Super+Ctrl+L"), L.t("lock")], [L.t("Super+A"), L.t("start or stop dictation")], [L.t("Super+K"), L.t("this list")],
                    [L.t("Print"), L.t("screenshot of an area")], [L.t("Shift+Print"), L.t("screenshot of the screen")],
                    [L.t("Ctrl+C / Ctrl+V"), L.t("copy and paste")], [L.t("Super+mouse"), L.t("move or resize a window")]
                ]
                Row {
                    required property var modelData
                    width: (rows.width - 16) / 2
                    Text { width: 165; text: parent.modelData[0]; color: Theme.accent; font.pixelSize: 12 }
                    Text { width: parent.width - 165; wrapMode: Text.WordWrap; text: parent.modelData[1]; color: Theme.text; font.pixelSize: 12 }
                }
            }
        }
    }
}
