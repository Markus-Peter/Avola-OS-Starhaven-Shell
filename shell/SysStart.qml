import QtQuick
import Quickshell

Column {
    id: part
    signal say(string text)
    spacing: 6

    property var entries: []
    property bool adding: false
    readonly property var found: {
        const wanted = search.text.trim().toLowerCase();
        return !adding ? [] : DesktopEntries.applications.values
            .filter(a => !a.noDisplay && a.name.toLowerCase().includes(wanted) && !entries.some(e => e.file === a.id + ".desktop"))
            .sort((a, b) => a.name.localeCompare(b.name)).slice(0, 8);
    }

    function ask(args, told) { System.ask(args, r => { entries = r; if (told) say(told); }, why => say(why)); }
    Component.onCompleted: ask(["starts"], "")

    Text { text: L.t("These programs start when you log in"); color: Theme.text; font.pixelSize: 13; font.bold: true }
    Text { visible: part.entries.length === 0; text: L.t("None yet."); color: Theme.text; opacity: 0.6; font.pixelSize: 12 }
    Repeater {
        model: part.entries
        Rectangle {
            id: row
            required property var modelData
            width: part.width
            height: 40
            radius: Theme.corner(32)
            color: Theme.field
            Text {
                x: 14
                width: parent.width - 180
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: row.modelData.name
                textFormat: Text.PlainText
                color: Theme.text
                font.pixelSize: 13
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                PushButton {
                    text: row.modelData.on ? L.t("On") : L.t("Off")
                    strong: row.modelData.on
                    onClicked: part.ask(["start-set", row.modelData.file, row.modelData.on ? "off" : "on"],
                        row.modelData.on ? L.t("%1 does not start any more.", row.modelData.name) : L.t("%1 starts with you.", row.modelData.name))
                }
                PushButton { text: L.t("Remove"); onClicked: part.ask(["start-remove", row.modelData.file], L.t("%1 is off the list.", row.modelData.name)) }
            }
        }
    }
    PushButton { text: part.adding ? L.t("Cancel") : L.t("Add a program"); onClicked: { part.adding = !part.adding; search.text = ""; } }
    Field { id: search; visible: part.adding; width: parent.width; hint: L.t("Search a program") }
    Repeater {
        model: part.found
        Line {
            required property var modelData
            label: modelData.name
            onClicked: {
                part.ask(["start-add", modelData.id], L.t("%1 starts with you.", modelData.name));
                part.adding = false;
            }
        }
    }
}
