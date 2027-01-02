// The Avola menu as an applet of its own.
import QtQuick
import Quickshell

Applet {
    id: menu
    required property var shell
    required property var barScreen

    // SLIDE: the system images.
    BarButton { icon: "images"; onClicked: Apps.open("io.github.markuspeter.BootcImageSwitcher") }
    PowerButton { icon: "logout"; command: ["hyprctl", "dispatch", "hl.dsp.exit()"] }
    PowerButton { icon: "restart"; command: ["systemctl", "reboot"] }
    PowerButton { icon: "power"; command: ["systemctl", "poweroff"] }

    // Avola settings, the only button with text; upright bars show just the icon.
    Rectangle {
        width: menu.vertical ? 28 : label.width + 34
        height: 26
        radius: Theme.corner(height)
        color: area.containsMouse || menu.shell.open === "settings" ? Theme.line : Theme.box
        Icon { x: menu.vertical ? 6 : 8; anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; name: "sliders" }
        Column {
            id: label
            visible: !menu.vertical
            x: 28
            anchors.verticalCenter: parent.verticalCenter
            Text { text: L.t("Avola"); color: Theme.barText; font.pixelSize: 10; font.bold: true }
            Text { text: L.t("settings"); color: Theme.barText; font.pixelSize: 9 }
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
    // Right click: for how long.
    BarButton {
        icon: Caffeine.on ? "cup-full" : "cup-empty"
        onClicked: Caffeine.toggle()
        onRightClicked: menu.shell.toggle("caffeine", menu.barScreen)
    }
    BarButton {
        icon: Settings.animations ? "run" : "stand"
        onClicked: Settings.animations = !Settings.animations
    }
    // All windows side by side, or all floating.
    BarButton {
        icon: Settings.tiling ? "tile" : "float"
        onClicked: Settings.tiling = !Settings.tiling
    }
}
