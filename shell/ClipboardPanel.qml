// What was copied before. A click copies it again.
import QtQuick
import Quickshell
import Quickshell.Io

Popup {
    id: panel
    centred: true
    cardWidth: 480
    cardHeight: 420

    property var entries: []

    function take(entry) {
        Quickshell.execDetached(["/usr/bin/bash", "-c",
            "printf '%s' \"$1\" | cliphist decode | wl-copy", "take", entry]);
        shell.open = "";
    }

    Process {
        running: true
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: panel.entries = text.split("\n").filter(l => l !== "").slice(0, 60)
        }
    }

    Text { id: heading; text: L.t("Clipboard"); color: Theme.text; font.pixelSize: 13; font.bold: true }
    Line {
        id: wipe
        anchors.bottom: parent.bottom
        width: parent.width
        label: L.t("Forget everything")
        onClicked: {
            Quickshell.execDetached(["cliphist", "wipe"]);
            panel.entries = [];
        }
    }
    ListView {
        anchors.top: heading.bottom
        anchors.topMargin: 8
        anchors.bottom: wipe.top
        width: parent.width
        clip: true
        model: panel.entries
        delegate: Line {
            required property string modelData
            width: ListView.view.width
            label: modelData.slice(modelData.indexOf("\t") + 1)
            onClicked: panel.take(modelData)
        }
    }
}
