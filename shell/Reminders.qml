// The waiting reminders. The timers belong to the system (avola-remind), so they
// go on when the shell restarts.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property var waiting: []            // [id, time, minutes left, text]
    function load() {
        System.run(["/usr/bin/avola-remind", "list"], "", (code, text) => {
            root.waiting = code === 0 && text !== "" ? text.split("\n").map(l => l.split("\t")) : [];
        });
    }
    function add(minutes, words) { System.run(["/usr/bin/avola-remind", String(minutes), words], "", () => root.load()); }
    function cancel(id) { System.run(["/usr/bin/avola-remind", "cancel", id], "", () => root.load()); }
}
