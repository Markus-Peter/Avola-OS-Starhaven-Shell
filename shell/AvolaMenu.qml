// The Avola menu as an applet of its own. Greyed buttons are not built yet.
import QtQuick
import Quickshell
import Quickshell.Hyprland

Applet {
    id: menu
    required property var shell
    required property var barScreen

    BarButton { icon: "images"; usable: false }
    PowerButton { icon: "logout"; command: ["hyprctl", "dispatch", "hl.dsp.exit()"] }
    PowerButton { icon: "restart"; command: ["systemctl", "reboot"] }
    PowerButton { icon: "power"; command: ["systemctl", "poweroff"] }

    // Avola settings, the only button with text.
    Rectangle {
        width: label.width + 34
        height: 26
        radius: Theme.corner(height)
        color: area.containsMouse || menu.shell.open === "settings" ? Theme.line : Theme.box
        Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "sliders" }
        Column {
            id: label
            x: 28
            anchors.verticalCenter: parent.verticalCenter
            Text { text: "Avola"; color: Theme.barText; font.pixelSize: 10; font.bold: true }
            Text { text: "settings"; color: Theme.barText; font.pixelSize: 9 }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: menu.shell.toggle("settings", menu.barScreen)
        }
    }

    // Do not disturb.
    BarButton {
        icon: Settings.dnd ? "bell-off" : "bell"
        onClicked: Settings.dnd = !Settings.dnd
    }
    BarButton { icon: "lock"; onClicked: menu.shell.lock() }
    BarButton { icon: "cup-empty"; usable: false }
    BarButton {
        icon: Settings.animations ? "run" : "stand"
        onClicked: Settings.animations = !Settings.animations
    }
    // The window in use: out of the tiles, or back.
    BarButton {
        icon: "float"
        onClicked: Hyprland.dispatch("hl.dsp.window.float({ action = 'toggle' })")
    }
}
