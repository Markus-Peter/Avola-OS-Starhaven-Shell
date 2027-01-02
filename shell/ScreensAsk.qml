// "Keep these settings?" in the middle of every screen, with a countdown.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "avola-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 380
    implicitHeight: 130
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Theme.corner(32)
        color: Theme.solidCard
        border.width: 1
        border.color: Theme.accent
        focus: true
        Keys.onEscapePressed: Screens.undo()

        Column {
            anchors.centerIn: parent
            spacing: 12
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: L.t("Keep these settings?")
                color: Theme.text
                font.pixelSize: 16
                font.bold: true
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: L.t("Going back in %1 seconds", Screens.left)
                color: Theme.text
                opacity: 0.7
                font.pixelSize: 12
            }
            Chips {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 200
                options: [["keep", L.t("Keep"), true], ["undo", L.t("Go back"), false]]
                onChosen: v => v === "keep" ? Screens.keep() : Screens.undo()
            }
        }
    }
}
