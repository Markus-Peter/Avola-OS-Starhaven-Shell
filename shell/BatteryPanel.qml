// Batteries of the laptop, the mouse and so on, and the power mode.
import QtQuick
import Quickshell.Services.UPower

Popup {
    id: panel
    applet: "tray"
    side: "right"
    cardWidth: 280
    cardHeight: rows.implicitHeight + 28
    Component.onCompleted: ChargeLimit.look()

    Column {
        id: rows
        width: parent.width
        spacing: 8

        Text {
            readonly property var b: Batteries.laptop
            visible: b !== null
            width: parent.width
            text: b === null ? "" : L.t("Battery") + " " + Batteries.percent(b) + " %"
                + (UPower.onBattery ? (b.timeToEmpty > 0 ? ", " + L.t("%1 left", Batteries.hours(b.timeToEmpty)) : "")
                    : b.timeToFull > 0 ? ", " + L.t("full in %1", Batteries.hours(b.timeToFull)) : ", " + L.t("plugged in"))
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
                    text: extra.modelData.model || L.t("Device")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font.pixelSize: 12
                }
                Text {
                    id: amount
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Batteries.percent(extra.modelData) + " %" + (Batteries.charging(extra.modelData) ? ", " + L.t("charging") : "")
                    color: Batteries.low(extra.modelData) ? Theme.warning : Theme.text
                    font.pixelSize: 12
                }
            }
        }
        Slider {
            visible: KeyLight.here
            title: L.t("Keyboard light")
            from: 0; to: Math.max(1, KeyLight.most); step: 1
            value: Math.max(0, KeyLight.level)
            shown: value === 0 ? L.t("off") : L.t("%1 of %2", value, KeyLight.most)
            onMoved: v => KeyLight.set(v)
        }
        Text { visible: Batteries.laptop !== null; text: L.t("Power mode"); color: Theme.text; opacity: 0.6; font.pixelSize: 11 }
        Line {
            visible: Batteries.laptop !== null
            label: L.t("Save power")
            on: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Line {
            visible: Batteries.laptop !== null
            label: L.t("Balanced")
            on: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Line {
            visible: Batteries.laptop !== null && PowerProfiles.hasPerformanceProfile
            label: L.t("Performance")
            on: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
        Line {
            visible: ChargeLimit.here
            label: L.t("Protect the battery")
            detail: ChargeLimit.on ? L.t("charges to about 80 %") : L.t("off")
            on: ChargeLimit.on
            onClicked: ChargeLimit.set(!ChargeLimit.on)
        }
    }
}
