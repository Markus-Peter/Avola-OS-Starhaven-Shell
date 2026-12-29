// Processor, graphics, memory, temperature and network, every two seconds.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property int cpu: 0
    property int memory: 0
    property int temperature: -1        // -1: this machine does not tell
    property int gpu: -1
    property real down: 0               // bytes a second
    property real up: 0

    function rate(bytes) {
        return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + "M" : Math.round(bytes / 1024) + "K";
    }

    Process {
        running: Settings.ready && Settings.isPlaced("meters")
        command: ["/usr/bin/bash", Quickshell.shellPath("meters.sh")]
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(" ").map(Number);
                if (v.length !== 6)
                    return;
                root.cpu = v[0];
                root.memory = v[1];
                root.temperature = v[2];
                root.gpu = v[3];
                root.down = v[4];
                root.up = v[5];
            }
        }
    }
}
