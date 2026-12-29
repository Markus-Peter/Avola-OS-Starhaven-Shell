// Pinned and open apps at the bottom. Right click keeps an app, or lets it go.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: dock

    readonly property bool floating: Settings.position === "float"
    readonly property int gap: floating ? Theme.floatGap : 0
    readonly property int bodyHeight: 46
    readonly property var monitor: Hyprland.monitorFor(screen)

    // Pinned apps first, then the other open ones.
    readonly property var items: {
        // The app list is read a moment after start: look again when it arrives.
        DesktopEntries.applications.values;
        const open = {};
        for (const t of ToplevelManager.toplevels.values) {
            const id = DesktopEntries.heuristicLookup(t.appId)?.id ?? t.appId;
            (open[id] = open[id] ?? []).push(t);
        }
        const list = Settings.pinned
            .filter(id => open[id] || DesktopEntries.byId(id))
            .map(id => ({ id: id, pinned: true, windows: open[id] ?? [] }));
        for (const id in open)
            if (!Settings.pinned.includes(id))
                list.push({ id: id, pinned: false, windows: open[id] });
        return list;
    }

    // Does a window on this screen's workspace reach down to the dock?
    readonly property bool covered: {
        const workspace = monitor?.activeWorkspace?.id;
        const top = (monitor?.y ?? 0) + screen.height - bodyHeight - gap;
        return Hyprland.toplevels.values.some(t => {
            const info = t.lastIpcObject;
            return t.workspace?.id === workspace && info?.at !== undefined
                && info.at[1] + info.size[1] > top;
        });
    }
    property bool revealed: false
    readonly property bool shown: Settings.dock === "always" || revealed
        || (Settings.dock === "covered" && !covered)

    WlrLayershell.namespace: "avola-dock"
    anchors { bottom: true }
    implicitWidth: Math.max(1, row.width + 20) + 2 * Theme.glow
    implicitHeight: gap + bodyHeight + Theme.glow
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Settings.dock === "always" ? gap + bodyHeight : 0
    color: "transparent"
    visible: items.length > 0
    mask: Region { item: dock.shown ? hover : strip }

    // Hyprland sends no event when a window is moved or resized.
    Timer {
        running: Settings.dock === "covered"
        repeat: true
        triggeredOnStart: true
        interval: 700
        onTriggered: Hyprland.refreshToplevels()
    }

    Item { id: strip; width: parent.width; height: 2; y: parent.height - height }

    Item {
        id: hover
        width: parent.width
        height: dock.gap + dock.bodyHeight
        y: parent.height - height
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
    }

    Timer { id: leave; interval: 450; onTriggered: dock.revealed = false }

    Item {
        width: parent.width
        height: parent.height
        y: dock.shown ? 0 : height
        Behavior on y {
            enabled: Settings.animations
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        Rectangle {
            x: Theme.glow
            y: parent.height - dock.gap - dock.bodyHeight
            width: parent.width - 2 * Theme.glow
            // On the edge, the lower corners are cut off.
            height: dock.bodyHeight + (dock.floating ? 0 : dock.bodyHeight / 2)
            radius: Theme.corner(dock.bodyHeight)
            color: Theme.bar
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.55)
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theme.accent
                shadowBlur: 1
                blurMax: 24
                shadowOpacity: 0.85
            }
        }

        Row {
            id: row
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - dock.gap - dock.bodyHeight + 3
            spacing: 4

            Repeater {
                model: dock.items
                Rectangle {
                    id: app
                    required property var modelData
                    readonly property var entry: DesktopEntries.byId(modelData.id)
                    readonly property bool active: modelData.windows.some(w => w.activated)
                    width: 40
                    height: 40
                    radius: Theme.corner(height)
                    color: active ? Qt.alpha(Theme.accent, 0.3) : (area.containsMouse ? Theme.line : "transparent")

                    Image {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        sourceSize: Qt.size(56, 56)
                        source: Quickshell.iconPath(app.entry?.icon ?? app.modelData.id, "application-x-executable")
                    }
                    Rectangle {
                        visible: app.modelData.windows.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height - 3
                        width: app.active ? 14 : 6
                        height: 3
                        radius: Theme.corner(height)
                        color: Theme.accent
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            const windows = app.modelData.windows;
                            if (event.button === Qt.RightButton) {
                                const id = app.modelData.id;
                                Settings.pinned = app.modelData.pinned
                                    ? Settings.pinned.filter(p => p !== id)
                                    : Settings.pinned.concat([id]);
                            } else if (windows.length === 0) {
                                app.entry?.execute();
                            } else {
                                // Several windows: each click takes the next one.
                                const now = windows.findIndex(w => w.activated);
                                windows[(now + 1) % windows.length].activate();
                            }
                        }
                    }
                }
            }
        }
    }
}
