// A bar over the whole width: the top bar, or the bottom panel.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell

    property string place: "top"        // "top", or "dock" for the bottom panel
    readonly property bool low: place === "dock"
    // The bar with the start button. Over a bottom panel, the top bar only holds applets.
    readonly property bool full: low === Settings.bottom
    readonly property var layout: Settings.layoutFor(screen)
    readonly property var zone: layout.zones[place]
    readonly property bool floating: Settings.position === "float"
    readonly property int gap: floating ? Theme.floatGap : 0
    readonly property int size: zone.size
    readonly property int room: Theme.glowRoom(Settings.haloBar)
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool covered: zone.hide === "covered"
        && shell.covered(monitor, 0, low ? screen.height - gap - size : 0, screen.width, gap + size)
    property bool revealed: false
    readonly property bool shown: zone.hide === "always" || revealed || (zone.hide === "covered" && !covered)
        || (shell.open !== "" && shell.openScreen === screen) || content.holding

    WlrLayershell.namespace: low ? "avola-dock" : "avola-topbar"
    anchors { top: !low; bottom: low; left: true; right: true }
    visible: full || (zone.on && Object.values(layout.at).includes(place))
    implicitHeight: gap + size + room
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: zone.hide === "always" ? gap + size : 0
    color: "transparent"
    // Clicks pass through the glow. A hidden bar keeps a thin strip at the edge.
    mask: Region { item: window.shown ? hover : strip }

    Item { id: strip; width: parent.width; height: 2; y: window.low ? parent.height - height : 0 }

    Item {
        id: hover
        width: parent.width
        height: window.gap + window.size
        y: window.low ? parent.height - height : 0
    }

    Timer {
        id: leave
        interval: 450
        onTriggered: window.revealed = false
    }

    // Around everything: an icon under the pointer must not count as "left".
    Item {
        anchors.fill: parent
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

        Item {
            width: parent.width
            height: parent.height
            y: window.shown ? 0 : window.low ? height : -height
            Behavior on y {
                enabled: Settings.animations
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            // The body with its glow. On the edge, the corners at the edge are cut off.
            GlowBox {
                strength: Settings.haloBar
                x: Theme.sideGap
                y: window.low ? window.room : window.floating ? window.gap : -window.size / 2
                width: parent.width - 2 * Theme.sideGap
                height: window.size + (window.floating ? 0 : window.size / 2)
                radius: Theme.corner(window.size)
            }

            // Laid out for a bar 32 high, then scaled to the chosen height.
            BarContent {
                id: content
                readonly property real k: window.size / 32
                x: Theme.sideGap + 10
                y: window.low ? window.room : window.gap
                width: (parent.width - 2 * x) / k
                height: 32
                scale: k
                transformOrigin: Item.TopLeft
                shell: window.shell
                barScreen: window.screen
                place: window.place
                full: window.full
            }
        }
    }
}
