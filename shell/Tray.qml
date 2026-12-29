// Icons of running apps, then sound, network and battery.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Row {
    id: tray
    spacing: 6

    Repeater {
        model: SystemTray.items.values
        Item {
            id: entry
            required property var modelData
            width: 20
            height: 26

            // One colour for all app icons, as decided.
            Image {
                id: picture
                anchors.centerIn: parent
                width: 18
                height: 18
                sourceSize: Qt.size(36, 36)
                source: entry.modelData.icon
                visible: false
            }
            MultiEffect {
                anchors.fill: picture
                source: picture
                brightness: 0.6
                colorization: 1
                colorizationColor: Theme.text
            }

            QsMenuAnchor {
                id: menu
                menu: entry.modelData.menu
                anchor.item: entry
                anchor.edges: Edges.Bottom
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    if (entry.modelData.hasMenu && (event.button === Qt.RightButton || entry.modelData.onlyMenu))
                        menu.open();
                    else
                        entry.modelData.activate();
                }
            }
        }
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    BarButton {
        id: sound
        readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
        anchors.verticalCenter: parent.verticalCenter
        usable: audio !== null
        icon: audio && !audio.muted ? "volume" : "volume-muted"
        onClicked: audio.muted = !audio.muted

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: wheel => {
                if (sound.audio)
                    sound.audio.volume = Math.max(0, Math.min(1, sound.audio.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)));
            }
        }
    }

    BarButton {
        id: network
        property bool online: false
        anchors.verticalCenter: parent.verticalCenter
        icon: online ? "network" : "network-off"

        Process {
            id: check
            command: ["nmcli", "-t", "-f", "STATE", "general"]
            stdout: StdioCollector {
                onStreamFinished: network.online = text.trim().startsWith("connected")
            }
        }
        Timer {
            running: true
            repeat: true
            triggeredOnStart: true
            interval: 5000
            onTriggered: check.running = true
        }
    }

    Row {
        visible: UPower.displayDevice.isLaptopBattery
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Icon { width: 18; height: 18; name: "battery" }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(UPower.displayDevice.percentage * 100) + "%"
            color: Theme.barText
            font.pixelSize: 11
        }
    }
}
