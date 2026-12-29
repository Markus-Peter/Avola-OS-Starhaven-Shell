// The two side panels of one edge: an upper and a lower one, for applets and apps.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell
    required property bool rightSide
    required property var modelData     // the screen

    readonly property var layout: Settings.layoutFor(modelData)
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int gap: Settings.position === "float" ? Theme.floatGap : 0
    readonly property int room: Theme.glowRoom(Settings.haloSide)
    readonly property var keys: rightSide ? ["p3", "p4"] : ["p1", "p2"]

    function used(key) {
        const zone = layout.zones[key];
        return Settings.sidePanels && zone.on
            && (zone.apps.length > 0 || Object.values(layout.at).includes(key));
    }
    readonly property int thickness: Math.max(0, ...keys.map(k => used(k) ? layout.zones[k].size : 0))

    WlrLayershell.namespace: rightSide ? "avola-side-right" : "avola-side-left"
    anchors { left: !rightSide; right: rightSide; top: true; bottom: true }
    visible: thickness > 0
    implicitWidth: Math.max(1, gap + thickness + room)
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: {
        const fixed = keys.map(k => used(k) && layout.zones[k].hide === "always" ? layout.zones[k].size : 0);
        const widest = Math.max(0, ...fixed);
        return widest > 0 ? widest + gap : 0;
    }
    color: "transparent"
    mask: Region {
        Region { item: upper.visible ? upper.hit : null }
        Region { item: lower.visible ? lower.hit : null }
    }

    SideBox { id: upper; win: window; key: window.keys[0]; middle: 0.27 }
    SideBox { id: lower; win: window; key: window.keys[1]; middle: 0.73 }
}
