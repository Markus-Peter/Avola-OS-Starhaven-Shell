// The settings: tabs, the chosen tab, and a line that says what happened.
import QtQuick

Item {
    id: content
    required property var shell
    property bool isWindow: false
    property string message: L.t("Changes apply at once and are kept.")
    readonly property int wanted: page.implicitHeight + 38 + scroll.y

    function say(text) { message = text; }

    // The screens come first, and nobody can miss them.
    Rectangle {
        id: screens
        width: parent.width
        height: 40
        radius: Theme.corner(height)
        color: over.containsMouse ? Theme.line : Theme.field
        border.width: 1
        border.color: Theme.accent
        Row {
            anchors.centerIn: parent
            spacing: 10
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "screens"; width: 20; height: 20 }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: L.t("Screen settings")
                color: Theme.text
                font.pixelSize: 14
                font.bold: true
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: L.t("place, size, scaling")
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 12
            }
        }
        MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                content.shell.open = "";
                content.shell.toggle("screens", null);
            }
        }
    }

    Chips {
        id: tabs
        y: screens.height + 10
        width: parent.width - 200
        options: [["layout", L.t("Layout")], ["bars", L.t("Bars")], ["glow", L.t("Halo")], ["look", L.t("Look")],
                ["power", L.t("Caffeine")], ["system", L.t("System")], ["sound", L.t("Sound…")]]
            .map(t => [t[0], t[1], content.shell.settingsTab === t[0]])
        // Sound is a menu of its own.
        onChosen: v => {
            if (v === "sound") {
                content.shell.open = "";
                content.shell.toggle(v, null);
            } else {
                content.shell.settingsTab = v;
            }
        }
    }
    Chips {
        anchors.right: parent.right
        y: tabs.y
        width: 190
        layoutDirection: Qt.RightToLeft
        options: content.isWindow ? [["panel", L.t("Close window"), false]]
            : [["window", L.t("Window"), false], ["pin", L.t("Pin"), content.shell.settingsPinned]]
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
        y: tabs.y + Math.max(36, tabs.height + 10)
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
