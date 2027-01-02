// Icons of running apps, then sound, network and battery.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Row {
    id: tray
    required property var shell
    required property var barScreen
    property bool low: false            // in a bar at the bottom: menus open upwards
    spacing: 6
    readonly property int symbol: Math.min(26, Math.round(32 * Settings.buttonSize / 100))     // as in BarButton

    Repeater {
        model: SystemTray.items.values
        Item {
            id: entry
            required property var modelData
            width: 20
            height: 26

            // One colour for all app icons, the theme's, like the symbols beside them.
            Image {
                id: picture
                anchors.centerIn: parent
                width: 18
                height: 18
                sourceSize: Qt.size(36, 36)
                source: entry.modelData.icon
                visible: false
            }
            // First bright, so that dark symbols show too, then painted. In one step white ones would glow.
            MultiEffect {
                id: bright
                anchors.fill: picture
                source: picture
                brightness: 0.6
                visible: false
                layer.enabled: true
                layer.textureSize: Qt.size(36, 36)
            }
            MultiEffect {
                anchors.fill: picture
                source: bright
                colorization: 1
                colorizationColor: Theme.accent
            }

            QsMenuAnchor {
                id: menu
                menu: entry.modelData.menu
                anchor.item: entry
                anchor.edges: tray.low ? Edges.Top : Edges.Bottom
                anchor.gravity: tray.low ? Edges.Top : Edges.Bottom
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
        icon: audio && !audio.muted ? "volume" : "volume-off"
        onClicked: tray.shell.toggle("sound", tray.barScreen)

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
        onClicked: tray.shell.toggle("network", tray.barScreen)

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

    BarButton {
        visible: Bluetooth.defaultAdapter !== null
        anchors.verticalCenter: parent.verticalCenter
        icon: "bluetooth"
        onClicked: tray.shell.toggle("bluetooth", tray.barScreen)
    }

    // The mouse's battery, then the laptop's.
    Row {
        id: mouseLevel
        readonly property var mouse: Batteries.mouse
        visible: mouse !== null
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Icon {
            width: tray.symbol
            height: width
            name: "mouse"
            MouseArea {
                anchors.fill: parent
                anchors.margins: -2
                onClicked: tray.shell.toggle("battery", tray.barScreen)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: mouseLevel.mouse ? Batteries.percent(mouseLevel.mouse) + "%" : ""
            color: mouseLevel.mouse && Batteries.low(mouseLevel.mouse) ? Theme.warning : Theme.barText
            font.pixelSize: 11
        }
    }
    Row {
        id: laptopLevel
        readonly property var battery: Batteries.laptop
        visible: battery !== null
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        BatteryIcon {
            width: tray.symbol
            height: width
            level: laptopLevel.battery?.percentage ?? 0
            low: laptopLevel.battery !== null && Batteries.low(laptopLevel.battery)
            charging: !UPower.onBattery
            mode: Batteries.mode
            MouseArea {
                anchors.fill: parent
                anchors.margins: -2
                onClicked: tray.shell.toggle("battery", tray.barScreen)
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: laptopLevel.battery ? Batteries.percent(laptopLevel.battery) + "%" : ""
            color: laptopLevel.battery && Batteries.low(laptopLevel.battery) ? Theme.empty : Theme.barText
            font.pixelSize: 11
        }
    }
}
