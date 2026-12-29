// The same settings as a window of its own: it can be moved, resized and tiled.
import QtQuick
import Quickshell

FloatingWindow {
    id: window
    required property var shell

    title: "Avola settings"
    implicitWidth: 740
    implicitHeight: 640
    color: Theme.card
    onClosed: shell.settingsWindow = false

    SettingsContent {
        anchors.fill: parent
        anchors.margins: 14
        shell: window.shell
        isWindow: true
    }
}
