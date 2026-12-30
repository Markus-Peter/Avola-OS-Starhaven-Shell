// A card over the desktop. A click outside or Esc closes it, or leads back to the menu it came from.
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
    // Out of a side panel it opens next to it, not over it.
    readonly property int beside: ["p1", "p2", "p3", "p4"].includes(layout.at[applet]) ? layout.zones[layout.at[applet]].size + 4 : 0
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
            : popup.side === "right" ? Math.max(8, parent.width - width - Theme.sideGap - 8 - popup.beside)
            : Math.min(parent.width - width - 8, Theme.sideGap + 8 + popup.beside)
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
            Keys.onEscapePressed: if (!popup.shell.goBack()) popup.close()
            Keys.onLeftPressed: popup.shell.goBack()
        }
    }
}
