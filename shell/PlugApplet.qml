// PLUG in a bar: the guitar. Upright, in a side panel, also one icon per category,
// with a dot for each app: filled is plugged in, a ring is unplugged.
import QtQuick

Applet {
    id: applet
    required property var shell
    required property var barScreen
    spacing: vertical ? 5 : 2

    function show(category) {
        const same = shell.open === "plug" && Plug.category === category;
        Plug.category = category;
        if (same || shell.open !== "plug")
            shell.toggle("plug", barScreen);
    }

    component Tile: Rectangle {
        id: tile
        property bool lit: false
        default property alias content: inside.data
        signal clicked
        width: 26
        height: 26
        radius: Theme.corner(height)
        color: lit ? Qt.alpha(Theme.accent, 0.32) : area.containsMouse ? Theme.line : "transparent"
        Item { id: inside; anchors.fill: parent }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: tile.clicked()
        }
    }
    // A number: this many apps wait for an answer.
    component Asks: Rectangle {
        property int count: 0
        visible: count > 0
        anchors { right: parent.right; top: parent.top; margins: -1 }
        width: 11
        height: 11
        radius: Theme.corner(height)
        color: Theme.accent
        Text { anchors.centerIn: parent; text: parent.count; color: Theme.accentText; font.pixelSize: 8; font.bold: true }
    }

    Tile {
        lit: applet.shell.open === "plug" && Plug.category === ""
        onClicked: applet.show("")
        PlugMark {
            anchors.centerIn: parent
            width: 26
            height: 26
            small: true
            mode: Plug.paused ? "unplugged" : "plugged"
            accent: Plug.paused || Plug.off ? Qt.alpha(Theme.barText, 0.6) : Theme.accent
            ink: Theme.barText
            ground: Theme.field
        }
        Asks { count: Plug.waiting.length }
    }

    Repeater {
        model: applet.vertical ? Plug.categories : []
        Column {
            id: entry
            required property var modelData
            readonly property bool dark: Plug.off || (!modelData.devices && (modelData.apps ?? []).length > 0 && Plug.online(modelData) === 0)
            spacing: 1
            Tile {
                anchors.horizontalCenter: parent.horizontalCenter
                lit: applet.shell.open === "plug" && Plug.category === entry.modelData.id
                onClicked: applet.show(entry.modelData.id)
                Icon {
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    opacity: entry.dark ? 0.45 : 1
                    name: "plug-" + entry.modelData.id
                    colour: Theme.barText
                }
                Asks { count: Plug.waiting.filter(w => w.category === entry.modelData.id).length }
            }
            Row {
                visible: !entry.modelData.devices && !Plug.off
                anchors.horizontalCenter: parent.horizontalCenter
                height: 4
                spacing: 1
                Repeater {
                    model: (entry.modelData.apps ?? []).slice(0, 5)
                    Rectangle {
                        required property var modelData
                        readonly property bool lit: modelData.on && !Plug.paused
                        width: 4
                        height: 4
                        radius: 2
                        color: lit ? Theme.accent : "transparent"
                        border.width: 1
                        border.color: lit ? Theme.accent : Qt.alpha(Theme.barText, 0.5)
                    }
                }
            }
        }
    }
}
