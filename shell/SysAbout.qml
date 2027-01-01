import QtQuick
import Quickshell

Column {
    id: part
    signal say(string text)
    property var shell: null
    spacing: 8

    property var info: ({ host: "", rows: [], ask: false })
    function load() { System.ask(["about"], r => info = r); }
    Component.onCompleted: load()

    Text { text: L.t("Computer name") + "  " + part.info.host; color: Theme.text; font.pixelSize: 13; font.bold: true }
    Field {
        id: host
        width: parent.width
        hint: L.t("New name, then Enter")
        onAccepted: v => {
            if (!/^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$/.test(v)) {
                part.say(L.t("Only letters, numbers and hyphens."));
                return;
            }
            System.admin(["host", v], "", (ok, why) => {
                part.say(ok ? L.t("This computer is called %1.", v) : why);
                host.text = "";
                part.load();
            });
        }
    }
    Repeater {
        model: part.info.rows
        Row {
            id: row
            required property var modelData
            width: part.width
            Text { width: 100; text: L.t(row.modelData[0]); color: Theme.accent; font.pixelSize: 12 }
            Text { width: part.width - 100; wrapMode: Text.WordWrap; text: L.said(row.modelData[1]); textFormat: Text.PlainText; color: Theme.text; font.pixelSize: 12 }
        }
    }
    PushButton {
        visible: part.info.ask === true
        strong: true
        text: L.t("Trust Avola's drivers\u2026")
        onClicked: { part.shell.installing = false; part.shell.driverKey = true; }
    }
    PushButton {
        text: L.t("Copy")
        onClicked: {
            Quickshell.execDetached(["wl-copy", part.info.rows.map(r => r[0] + ": " + r[1]).join("\n")]);
            part.say(L.t("Copied."));
        }
    }
}
