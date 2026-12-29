// A card over the desktop. A click outside or Esc closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: popup
    required property var shell
    property alias cardWidth: card.width
    property alias cardHeight: card.height
    default property alias content: inner.data

    screen: shell.openScreen
    WlrLayershell.namespace: "avola-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    MouseArea {
        anchors.fill: parent
        onClicked: popup.shell.open = ""
    }

    Rectangle {
        id: card
        x: Theme.sideGap + 8
        y: Theme.floatGap + Theme.barHeight + 8
        radius: 16
        color: Theme.card
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.7)

        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: 14
            focus: true
            Keys.onEscapePressed: popup.shell.open = ""
        }
    }
}
