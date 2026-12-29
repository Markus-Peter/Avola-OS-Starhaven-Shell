import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell

    readonly property var zone: Settings.layoutFor(screen).zones.top
    readonly property bool floating: Settings.position === "float"
    readonly property int gap: floating ? Theme.floatGap : 0
    readonly property int size: zone.size
    readonly property int room: Theme.glowRoom(Settings.haloBar)
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool covered: zone.hide === "covered"
        && shell.covered(monitor, 0, 0, screen.width, gap + size)
    property bool revealed: false
    readonly property bool shown: zone.hide === "always" || revealed || (zone.hide === "covered" && !covered)
        || (shell.open !== "" && shell.openScreen === screen)

    WlrLayershell.namespace: "avola-topbar"
    anchors { top: true; left: true; right: true }
    implicitHeight: gap + size + room
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: zone.hide === "always" ? gap + size : 0
    color: "transparent"
    // Clicks pass through the glow. A hidden bar keeps a thin strip at the edge.
    mask: Region { item: window.shown ? hover : strip }

    Item { id: strip; width: parent.width; height: 2 }

    Item {
        id: hover
        width: parent.width
        height: window.gap + window.size

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    leave.stop();
                    window.revealed = true;
                } else {
                    leave.restart();
                }
            }
        }
    }

    Timer {
        id: leave
        interval: 450
        onTriggered: window.revealed = false
    }

    Item {
        width: parent.width
        height: parent.height
        y: window.shown ? 0 : -height
        Behavior on y {
            enabled: Settings.animations
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // The body with its glow. On the edge, the upper corners are cut off.
        GlowBox {
            strength: Settings.haloBar
            x: Theme.sideGap
            y: window.floating ? window.gap : -window.size / 2
            width: parent.width - 2 * Theme.sideGap
            height: window.size + (window.floating ? 0 : window.size / 2)
            radius: Theme.corner(window.size)
        }

        // Laid out for a bar 32 high, then scaled to the chosen height.
        BarContent {
            readonly property real k: window.size / 32
            x: Theme.sideGap + 10
            y: window.gap
            width: (parent.width - 2 * x) / k
            height: 32
            scale: k
            transformOrigin: Item.TopLeft
            shell: window.shell
            barScreen: window.screen
        }
    }
}
