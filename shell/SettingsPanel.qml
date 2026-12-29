// The Avola settings, dropped down under the bar.
import QtQuick

Popup {
    id: panel
    cardWidth: 720
    cardHeight: Math.min(content.wanted + 28, screen.height - layout.zones.top.size - (Settings.bottom ? layout.zones.dock.size : 0) - 40)
    pinned: shell.settingsPinned

    SettingsContent {
        id: content
        anchors.fill: parent
        shell: panel.shell
    }
}
