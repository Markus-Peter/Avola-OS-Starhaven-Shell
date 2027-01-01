// Pinned and open apps, for the dock and the bottom panel. Right click keeps an app, or lets it go.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Row {
    id: dock
    required property var barScreen
    property int bodyHeight: 32
    readonly property var monitor: Hyprland.monitorFor(barScreen)
    property var menuFor: null          // the icon whose right-click menu is open

    height: bodyHeight - 6
    spacing: 4

    // Which windows belong in this dock.
    function counts(t) {
        const h = hyprWindow(t);
        if (!h)
            return true;
        if (Settings.screens === "all" && Quickshell.screens.length > 1 && h.monitor?.name !== monitor?.name)
            return false;
        return Settings.openApps === "all" || minimized(t) || h.workspace?.id === monitor?.activeWorkspace?.id;
    }

    // Pinned apps first, then the other open ones.
    readonly property var items: {
        // The app list is read a moment after start: look again when it arrives.
        DesktopEntries.applications.values;
        const open = {};
        for (const t of ToplevelManager.toplevels.values) {
            if (!counts(t))
                continue;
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

    Repeater {
        model: dock.items
        Rectangle {
            id: app
            required property var modelData
            readonly property var entry: DesktopEntries.byId(modelData.id)
            readonly property bool active: modelData.windows.some(w => w.activated)
            width: dock.bodyHeight - 6
            height: width
            radius: Theme.corner(height)
            color: active ? Qt.alpha(Theme.accent, 0.3) : (area.containsMouse ? Theme.line : "transparent")

            Image {
                anchors.centerIn: parent
                width: Math.round(dock.bodyHeight * 0.6)
                height: width
                sourceSize: Qt.size(width * 2, width * 2)
                source: Icons.picture(app.entry?.icon ?? app.modelData.id, "application-x-executable")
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
                        Apps.start(app.entry);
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
                    label: L.t("New window")
                    onClicked: { Apps.start(menu.app.entry); dock.menuFor = null; }
                }
                Line {
                    label: menu.app?.modelData.pinned ? L.t("Remove from here") : L.t("Keep here")
                    onClicked: {
                        const id = menu.app.modelData.id;
                        const pinned = menu.app.modelData.pinned;
                        dock.menuFor = null;
                        Settings.pinned = pinned ? Settings.pinned.filter(p => p !== id) : Settings.pinned.concat([id]);
                    }
                }
                Line {
                    visible: (menu.app?.modelData.windows.length ?? 0) > 0
                    label: L.t("Minimize")
                    onClicked: { menu.app.modelData.windows.forEach(t => dock.minimize(t)); dock.menuFor = null; }
                }
                Line {
                    visible: (menu.app?.modelData.windows.length ?? 0) > 0
                    label: L.t("Close")
                    onClicked: { menu.app.modelData.windows.forEach(t => t.close()); dock.menuFor = null; }
                }
            }
        }
    }
}
