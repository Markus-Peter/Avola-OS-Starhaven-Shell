import QtQuick
import Quickshell
import Quickshell.Hyprland

Item {
    id: content
    required property var shell
    required property var barScreen

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        // Start button: the Avola mark in its own colours.
        Item {
            width: 28
            height: 28
            Image {
                anchors.centerIn: parent
                width: 24
                height: 24
                sourceSize: Qt.size(48, 48)
                source: Qt.resolvedUrl("icons/start.svg")
            }
            MouseArea {
                anchors.fill: parent
                onClicked: content.shell.toggle("launcher", content.barScreen)
            }
        }

        // Four workspaces, and more while they are in use.
        Row {
            spacing: 4
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: {
                    const ids = [1, 2, 3, 4];
                    for (const ws of Hyprland.workspaces.values)
                        if (ws.id > 4)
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
                    radius: 6
                    color: active ? Qt.alpha(Theme.accent, 0.35) : "transparent"
                    border.width: active ? 1 : 0
                    border.color: Theme.accent
                    Text {
                        anchors.centerIn: parent
                        text: box.modelData
                        color: Theme.text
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

        // The Avola menu. Greyed buttons are not built yet.
        Row {
            spacing: 2
            leftPadding: 8
            anchors.verticalCenter: parent.verticalCenter

            BarButton { icon: "images"; usable: false }
            PowerButton { icon: "logout"; command: ["hyprctl", "dispatch", "hl.dsp.exit()"] }
            PowerButton { icon: "restart"; command: ["systemctl", "reboot"] }
            PowerButton { icon: "power"; command: ["systemctl", "poweroff"] }

            // Avola settings, the only button with text.
            Rectangle {
                width: label.width + 34
                height: 26
                radius: 13
                color: hoverArea.containsMouse || content.shell.open === "settings" ? Theme.line : Theme.field
                anchors.verticalCenter: parent.verticalCenter
                Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "sliders" }
                Column {
                    id: label
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "Avola"; color: Theme.accent; font.pixelSize: 10; font.bold: true }
                    Text { text: "settings"; color: Theme.text; font.pixelSize: 9 }
                }
                MouseArea {
                    id: hoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: content.shell.toggle("settings", content.barScreen)
                }
            }

            BarButton { icon: "bell"; usable: false }
            BarButton { icon: "lock"; usable: false }
            BarButton { icon: "cup-empty"; usable: false }
            BarButton {
                icon: Settings.animations ? "run" : "stand"
                onClicked: Settings.animations = !Settings.animations
            }
            BarButton { icon: "float"; usable: false }
        }
    }

    Column {
        anchors.centerIn: parent
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.text
            font.pixelSize: 13
            font.bold: true
            font.features: ({ "tnum": 1 })
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Qt.locale("de_AT"), "ddd d. MMM")
            color: Theme.text
            opacity: 0.85
            font.pixelSize: 10
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // Terminal buttons.
        Rectangle {
            width: terminals.width + 8
            height: 26
            radius: 13
            color: Theme.field
            anchors.verticalCenter: parent.verticalCenter
            Row {
                id: terminals
                anchors.centerIn: parent
                BarButton {
                    icon: "bar-terminal"
                    onClicked: Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("dropdown-terminal.sh")])
                }
                // Claude CLI is not in the image yet.
                BarButton { icon: "bar-chat"; usable: false }
            }
        }

        Tray {
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
