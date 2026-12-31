// Batteries of the laptop, the mouse and so on, and the power mode.
import QtQuick
import Quickshell.Services.UPower

Popup {
    id: panel
    applet: "tray"
    side: "right"
    cardWidth: 280
    cardHeight: rows.implicitHeight + 28

    Column {
        id: rows
        width: parent.width
        spacing: 8

        Text {
            readonly property var b: Batteries.laptop
            visible: b !== null
            width: parent.width
            text: b === null ? "" : "Battery " + Batteries.percent(b) + " %"
                + (UPower.onBattery ? (b.timeToEmpty > 0 ? ", " + Batteries.hours(b.timeToEmpty) + " left" : "")
                    : b.timeToFull > 0 ? ", full in " + Batteries.hours(b.timeToFull) : ", plugged in")
            color: Theme.text
            font.pixelSize: 13
            font.bold: true
        }
        Repeater {
            model: Batteries.extras
            Item {
                id: extra
                required property var modelData
                width: rows.width
                height: 24
                Text {
                    width: parent.width - amount.width - 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: extra.modelData.model || "Device"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font.pixelSize: 12
                }
                Text {
                    id: amount
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Batteries.percent(extra.modelData) + " %" + (Batteries.charging(extra.modelData) ? ", charging" : "")
                    color: Batteries.low(extra.modelData) ? Theme.warning : Theme.text
                    font.pixelSize: 12
                }
            }
        }
        Slider {
            visible: KeyLight.here
            title: "Keyboard light"
            from: 0; to: Math.max(1, KeyLight.most); step: 1
            value: Math.max(0, KeyLight.level)
            shown: value === 0 ? "off" : value + " of " + KeyLight.most
            onMoved: v => KeyLight.set(v)
        }
        Text { visible: Batteries.laptop !== null; text: "Power mode"; color: Theme.text; opacity: 0.6; font.pixelSize: 11 }
        Line {
            visible: Batteries.laptop !== null
            label: "Save power"
            on: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Line {
            visible: Batteries.laptop !== null
            label: "Balanced"
            on: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Line {
            visible: Batteries.laptop !== null && PowerProfiles.hasPerformanceProfile
            label: "Performance"
            on: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
    }
}
