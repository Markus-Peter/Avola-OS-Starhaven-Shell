// Starts programs. Each one gets a unit of its own, named after its menu entry:
// PLUG knows programs by that name, and one that hangs does not take others along.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // For the image's test: asks the dock for the menu of a program (DockMenu.qml).
    signal menuAsked(string id, string label)
    property string menuAnswer: ""

    // systemd's spelling: anything but letters, digits, ":", "_" and "." becomes \x2d
    function escaped(id) {
        return Array.from(unescape(encodeURIComponent(id)), (c, i) => /[A-Za-z0-9:_]/.test(c) || (c === "." && i > 0) ? c
            : "\\x" + c.charCodeAt(0).toString(16).padStart(2, "0")).join("");
    }
    function run(id, command, folder) {
        const unit = "app-" + escaped(id) + "-" + Math.floor(Math.random() * 0xffffffff).toString(16) + ".scope";
        Quickshell.execDetached({
            command: ["systemd-run", "--user", "--scope", "--quiet", "--collect", "--slice=app.slice", "--unit=" + unit, "--"].concat(command),
            workingDirectory: folder || Quickshell.env("HOME")
        });
    }
    function start(entry) {
        if (entry)
            run(entry.id, (entry.runInTerminal ? ["kitty"] : []).concat(entry.command), entry.workingDirectory);
    }
    // A program of ours by its menu entry.
    function open(id) { start(DesktopEntries.byId(id)); }
}
