// Bluetooth on or off, and the devices.
import QtQuick
import Quickshell.Bluetooth

Popup {
    id: panel
    applet: "tray"
    side: "right"
    cardWidth: 320
    cardHeight: rows.implicitHeight + 28

    readonly property var adapter: Bluetooth.defaultAdapter

    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false

    Column {
        id: rows
        width: parent.width
        spacing: 6

        Text { text: "Bluetooth"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Line {
            label: panel.adapter?.enabled ? "Bluetooth is on – turn off" : "Bluetooth is off – turn on"
            onClicked: panel.adapter.enabled = !panel.adapter.enabled
        }
        Line {
            visible: panel.adapter?.enabled ?? false
            label: panel.adapter?.discovering ? "Searching... – stop" : "Search for new devices"
            onClicked: panel.adapter.discovering = !panel.adapter.discovering
        }
        Repeater {
            model: (panel.adapter?.enabled ? Bluetooth.devices.values : []).slice(0, 10)
            Line {
                required property var modelData
                label: modelData.name || modelData.address
                detail: modelData.connected ? "connected" : (modelData.paired ? "" : "new")
                on: modelData.connected
                onClicked: {
                    if (modelData.connected)
                        modelData.disconnect();
                    else if (modelData.paired)
                        modelData.connect();
                    else {
                        modelData.trusted = true;
                        modelData.pair();
                    }
                }
            }
        }
    }
}
