// Behind everything.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    WlrLayershell.namespace: "avola-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.desktop

    Scene { anchors.fill: parent; barScreen: screen }
}
