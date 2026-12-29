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

        AvolaMenu {
            anchors.verticalCenter: parent.verticalCenter
            shell: content.shell
            barScreen: content.barScreen
        }
    }

    Column {
        anchors.centerIn: parent
        // A click shows the month.
        TapHandler { onTapped: content.shell.toggle("calendar", content.barScreen) }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.barText
            font.pixelSize: 13
            font.bold: true
            font.features: ({ "tnum": 1 })
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Qt.locale("de_AT"), "ddd d. MMM")
            color: Theme.barText
            opacity: 0.85
            font.pixelSize: 10
        }
    }

    Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        // Terminal buttons.
        Applet {
            anchors.verticalCenter: parent.verticalCenter
            BarButton {
                icon: "bar-terminal"
                onClicked: Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("dropdown-terminal.sh")])
            }
            // Claude CLI is not in the image yet.
            BarButton { icon: "bar-chat"; usable: false }
        }

        Tray {
            anchors.verticalCenter: parent.verticalCenter
            shell: content.shell
            barScreen: content.barScreen
        }
    }
}
