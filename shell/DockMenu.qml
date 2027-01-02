// The right-click menu of an icon in the dock or the bottom panel.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PopupWindow {
    id: menu
    required property var dock
    readonly property var app: dock.menuFor
    readonly property var entry: app?.entry ?? null
    readonly property var windows: app?.modelData.windows ?? []
    // What Maximize, Float and Move act on: the window in use, else the first one.
    property var target: null
    readonly property var info: dock.hyprWindow(target)
    readonly property bool away: target !== null && dock.minimized(target)
    property bool sure: false           // "Force quit" was clicked once

    // The program's own commands, and the one that opens a new window.
    readonly property var commands: Array.from(entry?.actions ?? [])
    readonly property var newWindow: commands.find(a => /^new-?window$/i.test(a.id)) ?? null
    readonly property var others: info?.monitor ? Quickshell.screens.filter(s => s.name !== info.monitor.name) : []

    visible: app !== null
    anchor.item: app
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    grabFocus: true
    onAppChanged: {
        sure = false;
        const list = app?.modelData.windows ?? [];
        target = list.find(t => t.activated) ?? list.find(t => !dock.minimized(t)) ?? list[0] ?? null;
        if (target)
            Hyprland.refreshToplevels();    // is it maximized or floating right now?
    }
    onVisibleChanged: if (!visible) dock.menuFor = null
    implicitWidth: 240
    implicitHeight: Math.max(1, entries.implicitHeight + 12)
    color: "transparent"

    function command(action) {
        if (action.command.length > 0)
            Apps.run(entry.id, (entry.runInTerminal ? ["kitty"] : []).concat(action.command), entry.workingDirectory);
        else
            action.execute();
        dock.menuFor = null;
    }
    // One command of Hyprland for the chosen window.
    function tell(what, rest) {
        if (info)
            Hyprland.dispatch("hl.dsp.window." + what + "({ window = 'address:0x" + info.address + "'" + (rest ? ", " + rest : "") + " })");
        dock.menuFor = null;
    }
    function float() {
        const screen = dock.barScreen, out = !(info?.lastIpcObject?.floating ?? false), w = info;
        tell("float", "action = 'toggle'");
        if (w && out) {
            const window = "window = 'address:0x" + w.address + "'";
            Hyprland.dispatch("hl.dsp.window.resize({ " + window + ", x = " + Math.round(screen.width * 0.6) + ", y = " + Math.round(screen.height * 0.65) + " })");
            Hyprland.dispatch("hl.dsp.window.center({ " + window + " })");
        }
    }
    function every(act) {
        const list = windows.slice();
        dock.menuFor = null;
        list.forEach(act);
    }

    // For the image's test: what the menu offers, and a click on one line.
    Connections {
        target: Apps
        enabled: menu.dock.barScreen === Quickshell.screens[0]
        function onMenuAsked(id, label) {
            menu.dock.openMenu(id);
            const lines = entries.children.filter(c => c.visible && c.label !== undefined);
            Apps.menuAnswer = lines.map(c => c.label).join(" | ");
            if (label !== "")
                lines.find(c => c.label === label)?.clicked();
            else
                menu.dock.menuFor = null;
        }
    }

    component Gap: Item {
        width: parent?.width ?? 0
        height: 9
        Rectangle { y: 4; x: 8; width: parent.width - 16; height: 1; color: Theme.line }
    }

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

            Repeater {
                model: menu.windows.length > 1 ? menu.windows : []
                Line {
                    required property var modelData
                    label: modelData.title || (menu.entry?.name ?? "")
                    on: modelData === menu.target
                    onClicked: {
                        const t = modelData;
                        menu.dock.menuFor = null;
                        menu.dock.minimized(t) ? menu.dock.restore(t) : t.activate();
                    }
                }
            }
            Gap { visible: menu.windows.length > 1 }

            Line {
                visible: menu.entry !== null
                label: menu.windows.length > 0 ? L.t("New window") : L.t("Open")
                onClicked: {
                    if (menu.newWindow && menu.windows.length > 0) {
                        menu.command(menu.newWindow);
                    } else {
                        Apps.start(menu.entry);
                        menu.dock.menuFor = null;
                    }
                }
            }
            Repeater {
                model: menu.commands.filter(a => a !== menu.newWindow).slice(0, 6)
                Line {
                    required property var modelData
                    label: modelData.name
                    onClicked: menu.command(modelData)
                }
            }
            Gap { visible: menu.target !== null && menu.entry !== null }

            Repeater {
                model: menu.target ? menu.others : []
                Line {
                    required property var modelData
                    label: menu.others.length === 1 ? L.t("Move to the other screen")
                        : L.t("Move to %1", /^(eDP|LVDS|DSI)/.test(modelData.name) ? L.t("Laptop") : modelData.model || modelData.name)
                    onClicked: menu.tell("move", "monitor = '" + modelData.name + "', follow = true")
                }
            }
            Line {
                visible: menu.target !== null && !menu.away
                label: (menu.info?.lastIpcObject?.fullscreen ?? 0) > 0 ? L.t("Normal size") : L.t("Maximize")
                onClicked: menu.tell("fullscreen", "mode = 'maximized', action = 'toggle'")
            }
            Line {
                visible: menu.target !== null && !menu.away
                label: menu.info?.lastIpcObject?.floating ? L.t("Back into the tiles") : L.t("Float")
                onClicked: menu.float()
            }
            Line {
                visible: menu.windows.some(t => !menu.dock.minimized(t))
                label: menu.windows.length > 1 ? L.t("Minimize all") : L.t("Minimize")
                onClicked: menu.every(t => menu.dock.minimize(t))
            }
            Gap { visible: menu.target !== null }

            Line {
                label: menu.app?.modelData.pinned ? L.t("Remove from here") : L.t("Keep here")
                onClicked: {
                    const id = menu.app.modelData.id, pinned = menu.app.modelData.pinned;
                    menu.dock.menuFor = null;
                    Settings.pinned = pinned ? Settings.pinned.filter(p => p !== id) : Settings.pinned.concat([id]);
                }
            }
            Line {
                visible: menu.target !== null
                label: menu.windows.length > 1 ? L.t("Close all") : L.t("Close")
                onClicked: menu.every(t => t.close())
            }
            Line {
                visible: menu.target !== null
                label: menu.sure ? L.t("Sure? Unsaved work is lost") : L.t("Force quit")
                colour: Theme.warning
                on: menu.sure
                onClicked: {
                    if (!menu.sure)
                        menu.sure = true;
                    else
                        menu.tell("kill");
                }
            }
        }
    }
}
