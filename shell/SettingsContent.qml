// The settings: tabs, the chosen tab, and a line that says what happened.
import QtQuick

Item {
    id: content
    required property var shell
    property bool isWindow: false
    property string message: "Changes apply at once and are kept."
    readonly property int wanted: page.implicitHeight + 38 + scroll.y

    function say(text) { message = text; }

    Chips {
        id: tabs
        width: parent.width - 150
        options: [["layout", "Layout"], ["bars", "Bars"], ["glow", "Halo"], ["look", "Look"],
                ["power", "Caffeine"], ["system", "System"], ["screens", "Screens…"], ["sound", "Sound…"]]
            .map(t => [t[0], t[1], content.shell.settingsTab === t[0]])
        // Screens and sound are menus of their own.
        onChosen: v => {
            if (v === "screens" || v === "sound") {
                content.shell.open = "";
                content.shell.toggle(v, null);
            } else {
                content.shell.settingsTab = v;
            }
        }
    }
    Chips {
        anchors.right: parent.right
        width: 140
        layoutDirection: Qt.RightToLeft
        options: content.isWindow ? [["panel", "Close window", false]]
            : [["window", "Window", false], ["pin", "Pin", content.shell.settingsPinned]]
        onChosen: v => {
            if (v === "pin") {
                content.shell.settingsPinned = !content.shell.settingsPinned;
            } else if (v === "window") {
                content.shell.open = "";
                content.shell.settingsWindow = true;
            } else {
                content.shell.settingsWindow = false;
            }
        }
    }

    Flickable {
        id: scroll
        y: Math.max(36, tabs.height + 10)
        width: parent.width
        height: parent.height - y - 26
        contentHeight: page.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: page
            width: scroll.width

            Loader {
                width: parent.width
                sourceComponent: ({ layout: layoutTab, bars: barsTab, glow: glowTab, power: powerTab, look: lookTab, system: systemTab })[content.shell.settingsTab]
            }
        }
    }

    Text {
        anchors.bottom: parent.bottom
        width: parent.width
        elide: Text.ElideRight
        text: content.message
        color: Theme.warning
        font.pixelSize: 11
    }

    Component { id: layoutTab; LayoutTab { shell: content.shell; onSay: text => content.say(text) } }
    Component { id: barsTab; BarsTab { shell: content.shell; onSay: text => content.say(text) } }
    Component { id: glowTab; GlowTab { shell: content.shell; onSay: text => content.say(text) } }
    Component { id: lookTab; LookTab { shell: content.shell; onSay: text => content.say(text) } }
    Component { id: systemTab; SystemTab { shell: content.shell; onSay: text => content.say(text) } }
    Component { id: powerTab; PowerTab { shell: content.shell; onSay: text => content.say(text) } }
}
