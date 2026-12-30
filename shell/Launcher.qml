// Search and app list.
import QtQuick
import Quickshell

Popup {
    id: launcher
    cardWidth: 420
    centred: true
    fullHeight: 440
    // Only as tall as the results need.
    cardHeight: Math.min(fullHeight, 28 + 34 + (apps.length > 0 ? 10 + apps.length * 34 : 0))

    readonly property var apps: {
        const wanted = search.text.trim().toLowerCase();
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay && (a.name.toLowerCase().includes(wanted) || (a.genericName ?? "").toLowerCase().includes(wanted)))
            .sort((a, b) => a.name.localeCompare(b.name));
    }

    function start(app) {
        if (!app)
            return;
        Apps.start(app);
        shell.open = "";
    }

    Rectangle {
        id: field
        width: parent.width
        height: 34
        radius: Theme.corner(height)
        color: Theme.field
        border.width: 1
        border.color: Theme.line

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            font.pixelSize: 14
            clip: true
            focus: true
            onTextChanged: list.currentIndex = 0
            onAccepted: launcher.start(launcher.apps[list.currentIndex])
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onEscapePressed: if (!launcher.shell.goBack()) launcher.shell.open = ""
            Keys.onLeftPressed: event => event.accepted = text === "" && launcher.shell.goBack()
            Component.onCompleted: forceActiveFocus()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text: "Search apps"
                color: Theme.text
                opacity: 0.45
                font.pixelSize: 14
            }
        }
    }

    ListView {
        id: list
        property var seen: null     // where the mouse was last
        anchors.top: field.bottom
        anchors.topMargin: 10
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        model: launcher.apps

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 34
            radius: Theme.corner(height)
            color: ListView.isCurrentItem ? Qt.alpha(Theme.accent, 0.3) : "transparent"

            Image {
                x: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                sourceSize: Qt.size(44, 44)
                source: Quickshell.iconPath(row.modelData.icon, true)
            }
            Text {
                x: 40
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                color: Theme.text
                font.pixelSize: 13
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // A resting mouse must not take the choice away from the keyboard.
                onPositionChanged: mouse => {
                    const at = mapToItem(null, mouse.x, mouse.y);
                    if (list.seen && Math.abs(at.x - list.seen.x) + Math.abs(at.y - list.seen.y) > 2)
                        list.currentIndex = row.index;
                    list.seen = at;
                }
                onClicked: launcher.start(row.modelData)
            }
        }
    }
}
