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

        Text { text: L.t("Bluetooth"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Line {
            label: panel.adapter?.enabled ? L.t("Bluetooth is on – turn off") : L.t("Bluetooth is off – turn on")
            onClicked: panel.adapter.enabled = !panel.adapter.enabled
        }
        Line {
            visible: panel.adapter?.enabled ?? false
            label: panel.adapter?.discovering ? L.t("Searching... – stop") : L.t("Search for new devices")
            onClicked: panel.adapter.discovering = !panel.adapter.discovering
        }
        Text {
            visible: Pairing.failed !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            text: L.t("That did not work. Switch the device to pairing (often: hold its Bluetooth button until it blinks) and click it again.")
            color: Theme.warning
            font.pixelSize: 11
        }
        Repeater {
            model: (panel.adapter?.enabled ? Bluetooth.devices.values : []).slice(0, 10)
            Line {
                required property var modelData
                label: modelData.name || modelData.address
                detail: modelData.address === Pairing.wanted ? L.t("connecting\u2026")
                    : modelData.address === Pairing.failed && !modelData.paired ? L.t("did not connect")
                    : !modelData.paired ? L.t("new") : modelData.connected ? L.t("connected") : ""
                on: modelData.paired && modelData.connected
                onClicked: {
                    if (!modelData.paired)
                        Pairing.pair(modelData);
                    else if (modelData.connected)
                        modelData.disconnect();
                    else
                        modelData.connect();
                }
            }
        }
    }
}
