// Battery and power mode.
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
            text: "Battery " + Math.round(UPower.displayDevice.percentage * 100) + " %"
                + (UPower.onBattery ? "" : ", plugged in")
            color: Theme.text
            font.pixelSize: 13
            font.bold: true
        }
        Line {
            label: "Save power"
            on: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
        Line {
            label: "Balanced"
            on: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        Line {
            visible: PowerProfiles.hasPerformanceProfile
            label: "Performance"
            on: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
    }
}
