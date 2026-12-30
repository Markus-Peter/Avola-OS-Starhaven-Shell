// The dock at the bottom: applets, then pinned and open apps.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: dock
    required property var shell

    readonly property var layout: Settings.layoutFor(screen)
    readonly property var zone: layout.zones.dock
    readonly property var applets: Settings.applets.map(a => a[0]).filter(a => layout.at[a] === "dock")
    readonly property bool floating: Settings.position === "float"
    readonly property int gap: floating ? Theme.floatGap : 0
    readonly property int bodyHeight: zone.size
    readonly property int room: Theme.glowRoom(Settings.haloSide)
    readonly property var monitor: Hyprland.monitorFor(screen)

    readonly property bool covered: zone.hide === "covered" && shell.covered(monitor,
        (screen.width - implicitWidth) / 2 + room, screen.height - bodyHeight - gap,
        implicitWidth - 2 * room, bodyHeight)
    property bool revealed: false
    readonly property bool shown: zone.hide === "always" || revealed || apps.menuFor !== null
        || (zone.hide === "covered" && !covered)

    WlrLayershell.namespace: "avola-dock"
    anchors { bottom: true }
    implicitWidth: Math.max(1, row.width + 20) + 2 * room
    implicitHeight: gap + bodyHeight + room
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: zone.hide === "always" ? gap + bodyHeight : 0
    color: "transparent"
    visible: zone.on && (apps.items.length > 0 || applets.length > 0)
    mask: Region { item: dock.shown ? hover : strip }

    Item { id: strip; width: parent.width; height: 2; y: parent.height - height }

    Item {
        id: hover
        width: parent.width
        height: dock.gap + dock.bodyHeight
        y: parent.height - height
    }

    Timer { id: leave; interval: 450; onTriggered: { dock.revealed = false; dock.shell.hides++; } }

    // Around everything: an icon under the pointer must not count as "left".
    Item {
        anchors.fill: parent
        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    leave.stop();
                    dock.revealed = true;
                } else {
                    leave.restart();
                }
            }
        }

        Item {
            width: parent.width
            height: parent.height
            y: dock.shown ? 0 : height
            Behavior on y {
                enabled: Settings.animations
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            GlowBox {
                strength: Settings.haloSide
                x: dock.room
                y: parent.height - dock.gap - dock.bodyHeight
                width: parent.width - 2 * dock.room
                // On the edge, the lower corners are cut off.
                height: dock.bodyHeight + (dock.floating ? 0 : dock.bodyHeight / 2)
                radius: Theme.corner(dock.bodyHeight)
            }

            Row {
                id: row
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - dock.gap - dock.bodyHeight + 3
                height: dock.bodyHeight - 6
                spacing: 4

                Repeater {
                    model: dock.applets
                    Slot {
                        required property string modelData
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData
                        shell: dock.shell
                        barScreen: dock.screen
                        k: dock.bodyHeight / 36
                    }
                }

                DockApps { id: apps; barScreen: dock.screen; bodyHeight: dock.bodyHeight }
            }
        }
    }
}
