// "Show numbers": which screen is which.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: number
    WlrLayershell.namespace: "avola-number"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 260
    implicitHeight: 260
    color: "transparent"
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Theme.corner(32)
        color: Theme.solidCard
        border.width: 2
        border.color: Theme.accent
        Text {
            anchors.centerIn: parent
            text: Screens.numberOf(number.screen.name)
            color: Theme.text
            font.pixelSize: 150
            font.bold: true
        }
    }
}
