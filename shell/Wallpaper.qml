// Supernova "Shockwave", behind everything.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "avola-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.desktop

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("wallpapers/shockwave-dark.jpg")
        fillMode: Image.PreserveAspectCrop
    }
}
