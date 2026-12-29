import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell

    readonly property bool floating: Settings.position === "float"
    readonly property int gap: floating ? Theme.floatGap : 0
    readonly property bool hides: Settings.topBar === "hidden"
    property bool revealed: false
    readonly property bool shown: !hides || revealed || (shell.open !== "" && shell.openScreen === screen)

    WlrLayershell.namespace: "avola-topbar"
    anchors { top: true; left: true; right: true }
    implicitHeight: gap + Theme.barHeight + Theme.glow
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: hides ? 0 : gap + Theme.barHeight
    color: "transparent"
    // Clicks pass through the glow. A hidden bar keeps a thin strip at the edge.
    mask: Region { item: window.shown ? hover : strip }

    Item { id: strip; width: parent.width; height: 2 }

    Item {
        id: hover
        width: parent.width
        height: window.gap + Theme.barHeight

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    leave.stop();
                    window.revealed = true;
                } else {
                    leave.restart();
                }
            }
        }
    }

    Timer {
        id: leave
        interval: 450
        onTriggered: window.revealed = false
    }

    Item {
        width: parent.width
        height: parent.height
        y: window.shown ? 0 : -height
        Behavior on y {
            enabled: Settings.animations
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // The body with its glow. On the edge, the upper corners are cut off.
        Rectangle {
            id: body
            x: Theme.sideGap
            y: window.floating ? window.gap : -Theme.barHeight / 2
            width: parent.width - 2 * Theme.sideGap
            height: Theme.barHeight + (window.floating ? 0 : Theme.barHeight / 2)
            radius: Theme.corner(Theme.barHeight)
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

        BarContent {
            x: Theme.sideGap + 10
            y: window.gap
            width: parent.width - 2 * x
            height: Theme.barHeight
            shell: window.shell
            barScreen: window.screen
        }
    }
}
