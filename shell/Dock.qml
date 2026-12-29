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
    function hyprWindow(t) {
        return Hyprland.toplevels.values.find(h => h.wayland === t);
    }
    function minimized(t) {
        return hyprWindow(t)?.workspace?.name === "special:minimized";
    }
    function dispatchFor(t, rest) {
        const h = hyprWindow(t);
        if (h)
            Hyprland.dispatch("hl.dsp.window.move({ window = 'address:0x" + h.address + "', " + rest + " })");
    }
    function minimize(t) {
        dispatchFor(t, "workspace = 'special:minimized', follow = false");
    }
    function restore(t) {
        dispatchFor(t, "workspace = " + (monitor?.activeWorkspace?.id ?? 1));
        t.activate();
    }

    property var menuFor: null          // the icon whose right-click menu is open
    property bool revealed: false
    readonly property bool shown: Settings.dock === "always" || revealed || menuFor !== null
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
                    // A short line: open. Faint: all its windows are minimized.
                    Rectangle {
                        visible: app.modelData.windows.length > 0
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: parent.height - 3
                        width: app.active ? 14 : 6
                        height: 3
                        radius: Theme.corner(height)
                        color: Theme.accent
                        opacity: app.modelData.windows.every(t => dock.minimized(t)) ? 0.4 : 1
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: event => {
                            const windows = app.modelData.windows;
                            const now = windows.findIndex(t => t.activated);
                            if (event.button === Qt.RightButton) {
                                dock.menuFor = dock.menuFor === app ? null : app;
                            } else if (windows.length === 0) {
                                app.entry?.execute();
                            } else if (windows.length === 1) {
                                // As on a taskbar: the window in use goes away again.
                                const t = windows[0];
                                if (dock.minimized(t))
                                    dock.restore(t);
                                else if (t.activated)
                                    dock.minimize(t);
                                else
                                    t.activate();
                            } else {
                                // Several windows: each click takes the next one.
                                const next = windows[(now + 1) % windows.length];
                                if (dock.minimized(next))
                                    dock.restore(next);
                                else
                                    next.activate();
                            }
                        }
                    }
                }
            }
        }
    }

    PopupWindow {
        id: menu
        readonly property var app: dock.menuFor
        visible: app !== null
        anchor.item: app
        anchor.edges: Edges.Top
        anchor.gravity: Edges.Top
        grabFocus: true
        onVisibleChanged: if (!visible) dock.menuFor = null
        implicitWidth: 200
        implicitHeight: Math.max(1, entries.implicitHeight + 12)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: Theme.corner(24)
            color: Theme.card
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.7)

            Column {
                id: entries
                x: 6
                y: 6
                width: parent.width - 12

                Line {
                    visible: !!menu.app?.entry
                    label: "New window"
                    onClicked: { menu.app.entry.execute(); dock.menuFor = null; }
                }
                Line {
                    label: menu.app?.modelData.pinned ? "Remove from the dock" : "Keep in the dock"
                    onClicked: {
                        const id = menu.app.modelData.id;
                        const pinned = menu.app.modelData.pinned;
                        dock.menuFor = null;
                        Settings.pinned = pinned ? Settings.pinned.filter(p => p !== id) : Settings.pinned.concat([id]);
                    }
                }
                Line {
                    visible: (menu.app?.modelData.windows.length ?? 0) > 0
                    label: "Minimize"
                    onClicked: { menu.app.modelData.windows.forEach(t => dock.minimize(t)); dock.menuFor = null; }
                }
                Line {
                    visible: (menu.app?.modelData.windows.length ?? 0) > 0
                    label: "Close"
                    onClicked: { menu.app.modelData.windows.forEach(t => t.close()); dock.menuFor = null; }
                }
            }
        }
    }
}
