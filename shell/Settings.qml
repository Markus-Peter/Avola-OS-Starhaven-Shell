// The choices made in the settings panel, kept in ~/.config/avola/shell.json.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool ready: false
    property alias topBar: data.topBar          // "always" or "hidden"
    property alias position: data.position      // "float" or "attach"
    property alias windowHalo: data.windowHalo
    property alias animations: data.animations

    readonly property string dir: Quickshell.env("HOME") + "/.config/avola"

    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: file.path = root.dir + "/shell.json"
    }

    FileView {
        id: file
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            // First start: write the standard choices.
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            root.ready = true;
        }

        JsonAdapter {
            id: data
            property string topBar: "always"
            property string position: "float"
            property bool windowHalo: false
            property bool animations: true
        }
    }
}
