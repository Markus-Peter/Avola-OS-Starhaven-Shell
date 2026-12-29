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
    property alias roundness: data.roundness    // 0 (square) to 100 (round)
    property alias barText: data.barText        // "theme" or "partner"
    property alias partner: data.partner
    property alias dock: data.dock              // "always", "covered" or "hidden"
    property alias pinned: data.pinned
    property alias dnd: data.dnd                // do not disturb
    property alias lockAfter: data.lockAfter    // minutes without input, 0 = never
    property alias sleepAfter: data.sleepAfter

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
            property int roundness: 100
            property string barText: "theme"
            property int partner: 0
            property string dock: "covered"
            property var pinned: ["kitty", "org.gnome.Nautilus", "org.mozilla.firefox"]
            property bool dnd: false
            property int lockAfter: 10
            property int sleepAfter: 30
        }
    }
}
