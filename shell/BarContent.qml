import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: content
    required property var shell
    required property var barScreen
    readonly property var at: Settings.layoutFor(barScreen).at
    function here(names) { return names.filter(n => at[n] === "top"); }

    Row {
        id: leftSide
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        // Start button: the Avola mark. The ring takes the bar's text colour,
        // the inner arch the theme colour.
        Item {
            width: 28
            height: 28
            Icon { anchors.centerIn: parent; width: 24; height: 24; name: "start-ring"; colour: Theme.barText }
            Icon { anchors.centerIn: parent; width: 24; height: 24; name: "start-core" }
            MouseArea {
                anchors.fill: parent
                onClicked: content.shell.toggle("launcher", content.barScreen)
            }
        }

        // Four workspaces, and more while they are in use.
        Row {
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                // With several screens, each bar shows its own screen's workspaces.
                model: {
                    const mine = ws => Quickshell.screens.length < 2 || ws.monitor?.name === content.barScreen.name;
                    const ids = [1, 2, 3, 4].filter(id => {
                        const ws = Hyprland.workspaces.values.find(w => w.id === id);
                        return ws ? mine(ws) : Settings.isMain(content.barScreen);
                    });
                    for (const ws of Hyprland.workspaces.values)
                        if (ws.id > 4 && mine(ws))
                            ids.push(ws.id);
                    return ids.sort((a, b) => a - b);
                }
                Rectangle {
                    id: box
                    required property int modelData
                    readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === modelData)
                    readonly property bool active: Hyprland.focusedWorkspace?.id === modelData
                    readonly property bool used: (workspace?.toplevels.values.length ?? 0) > 0
                    width: 34
                    height: 24
                    radius: Theme.corner(height)
                    color: active ? Qt.alpha(Theme.accent, 0.6) : Theme.box
                    Text {
                        anchors.centerIn: parent
                        text: box.modelData
                        color: Theme.barText
                        opacity: box.active || box.used ? 1 : 0.45
                        font.pixelSize: 12
                        font.bold: box.active
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + box.modelData + " })")
                        onWheel: wheel => {
                            const now = Hyprland.focusedWorkspace?.id ?? 1;
                            const next = Math.max(1, Math.min(4, now + (wheel.angleDelta.y < 0 ? 1 : -1)));
                            Hyprland.dispatch("hl.dsp.focus({ workspace = " + next + " })");
                        }
                    }
                }
            }
        }

        Repeater {
            model: content.here(["menu"])
            Slot {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                name: modelData
                shell: content.shell
                barScreen: content.barScreen
            }
        }
    }

    // The clock sits in the middle, is pushed aside when buttons need the
    // room, and springs back.
    Row {
        id: middle
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(Math.max(leftSide.width + 10,
            Math.min((parent.width - width) / 2, parent.width - rightSide.width - 10 - width)))
        Behavior on x {
            enabled: Settings.animations
            SpringAnimation { spring: 4; damping: 0.4; epsilon: 0.5 }
        }
        Repeater {
            model: content.here(["clock"])
            Slot {
                required property string modelData
                name: modelData
                shell: content.shell
                barScreen: content.barScreen
            }
        }
    }

    Row {
        id: rightSide
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Repeater {
            model: content.here(["weather", "terminals", "meters", "plug"])
            Slot {
                required property string modelData
                anchors.verticalCenter: parent.verticalCenter
                name: modelData
                shell: content.shell
                barScreen: content.barScreen
            }
        }

        Tray {
            anchors.verticalCenter: parent.verticalCenter
            shell: content.shell
            barScreen: content.barScreen
        }
    }
}
