// Pictures of apps. Qt reads the icon set once, at the start; PTLA-portal draws a coloured set at any
// time. So the coloured ones are taken straight from its folder, everything else from Qt.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string folder: ""
    property var coloured: ({})
    property int version: 0         // a new address, or the old picture stays

    function picture(name, spare) {
        if (!name)
            return "";
        if (name.startsWith("/"))
            return "file://" + name;
        if (coloured[name])
            return "file://" + folder + "/" + encodeURIComponent(name) + ".png?" + version;
        return spare === undefined ? Quickshell.iconPath(name, true) : Quickshell.iconPath(name, spare);
    }

    Process {
        id: look
        running: true
        command: ["bash", "-c", `mkdir -p "\${XDG_STATE_HOME:-$HOME/.local/state}/avola"
            t=$(gsettings get org.gnome.desktop.interface icon-theme | tr -d "'")
            d="\${XDG_DATA_HOME:-$HOME/.local/share}/icons/$t/128x128/apps"
            echo "$d"
            [[ $t != Avola-Tinted-* ]] || ls "$d"`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n"), found = {};
                for (const file of lines.slice(1))
                    if (file.endsWith(".png"))
                        found[file.slice(0, -4)] = true;
                root.folder = lines[0];
                root.version++;
                root.coloured = found;
                state.path = (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/avola/icons.json";
            }
        }
    }
    // PTLA-portal writes this when a set is finished.
    FileView { id: state; printErrors: false; watchChanges: true; onFileChanged: wait.restart() }
    Timer { id: wait; interval: 400; onTriggered: look.running ? wait.restart() : look.running = true }
}
