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
    property bool centred: false
    property string name: ""            // a card with a pin has a name
    property bool pinned: shell.kept[name] !== undefined    // stays open, the desktop stays usable
    function close() {
        if (shell.kept[name] !== undefined)
            shell.shut(name);
        else
            shell.open = "";
    }
    property string side: "left"        // "left", "middle" or "right", under the bar
    // Whose panel this is: it opens beside the bar that holds this applet.
    property string applet: "menu"
    readonly property var layout: Settings.layoutFor(screen)
    readonly property bool low: Settings.bottom && layout.at[applet] !== "top"
    readonly property int away: Theme.floatGap + 8 + layout.zones[low ? "dock" : "top"].size
    // The tallest a centred card gets; its upper edge stays put while it shrinks.
    property int fullHeight: card.height

    screen: shell.kept[name] ?? shell.openScreen
    WlrLayershell.namespace: "avola-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    mask: Region { item: popup.pinned ? card : everything }

    MouseArea {
        id: everything
        anchors.fill: parent
        onClicked: popup.close()
    }

    Rectangle {
        id: card
        x: popup.centred || popup.side === "middle" ? Math.round((parent.width - width) / 2)
            : popup.side === "right" ? parent.width - width - Theme.sideGap - 8 : Theme.sideGap + 8
        y: popup.centred ? Math.round((parent.height - popup.fullHeight) / 2) : popup.low ? parent.height - height - popup.away : popup.away
        radius: Theme.corner(32)
        color: Theme.card
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.7)

        MouseArea { anchors.fill: parent }

        Item {
            id: inner
            anchors.fill: parent
            anchors.margins: 14
            focus: true
            Keys.onEscapePressed: popup.close()
        }
    }
}
