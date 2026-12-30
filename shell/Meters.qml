// The values behind the meters and PULSE, one set each second from pulse.py.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var now: ({})              // the latest set
    property int tick: 0                // counts up with each set; the graphs follow it
    readonly property int kept: 120     // two minutes
    readonly property var past: ({ cpu: [], mem: [], down: [], up: [], read: [], write: [], gpu: [[], [], [], []] })
    property int viewers: 0             // open PULSE cards
    onViewersChanged: if (source.running) source.tell()

    readonly property int cpu: Math.round(now.cpu ?? 0)
    readonly property int memory: Math.round(now.mem ?? 0)
    readonly property int temperature: Math.round(now.temp ?? -1)       // -1: this machine does not tell
    readonly property var gpus: now.gpus ?? []
    readonly property int gpu: Math.round(gpus[0]?.usage ?? -1)
    readonly property int gpuTemperature: Math.round(gpus[0]?.temp ?? -1)
    readonly property real down: now.down ?? 0                          // bytes a second
    readonly property real up: now.up ?? 0

    function rate(bytes) {
        return bytes >= 1048576 ? (bytes / 1048576).toFixed(1) + "M" : Math.round(bytes / 1024) + "K";
    }
    function size(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (bytes >= 1000 && i < units.length - 1) {
            bytes /= 1000;
            i++;
        }
        return (bytes >= 100 || i === 0 ? Math.round(bytes) : bytes.toFixed(1)) + " " + units[i];
    }
    function clock(mhz) { return mhz >= 1000 ? (mhz / 1000).toFixed(2) + " GHz" : Math.round(mhz) + " MHz"; }

    function push(list, value) {
        list.push(value ?? 0);
        if (list.length > kept)
            list.shift();
    }
    function take(set) {
        now = set;
        for (const name of ["cpu", "mem", "down", "up", "read", "write"])
            push(past[name], set[name]);
        set.gpus.forEach((g, i) => push(past.gpu[i], g.usage));
        tick++;
    }

    Process {
        id: source
        function tell() { write(root.viewers > 0 ? "open\n" : "closed\n"); }
        running: Settings.ready && (Settings.isPlaced("meters") || root.viewers > 0)
        command: ["/usr/bin/python3", "-B", Quickshell.shellPath("pulse.py")]
        stdinEnabled: true
        onStarted: tell()
        stdout: SplitParser { onRead: line => root.take(JSON.parse(line)) }
    }
}
