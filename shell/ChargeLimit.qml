// Charge only to about 80 %: only on laptops that can do it (charge-limit.sh).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool here: false
    property bool on: false

    function run(args) {
        System.run(["/usr/bin/bash", Quickshell.shellPath("charge-limit.sh")].concat(args), "", (code, text) => {
            here = text.trim() !== "";
            on = text.trim() === "on";
        });
    }
    function look() { run([]); }
    function set(value) { on = value; run([value ? "on" : "off"]); }
    Component.onCompleted: look()
}
