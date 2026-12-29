// Screen shape, size and scaling. A change stays only when you say so.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var monitors: []       // from hyprctl
    property var pending: null      // { monitor, before, after } while we ask
    property int left: 0            // seconds until the change is undone

    function refresh() { list.running = true; }

    function modesOf(monitor) {
        return (monitor?.availableModes ?? []).map(text => {
            const m = text.match(/^(\d+)x(\d+)@([\d.]+)/);
            return m ? { w: Number(m[1]), h: Number(m[2]), rate: Number(m[3]) } : null;
        }).filter(m => m);
    }
    function shapeOf(w, h) {
        const r = w / h;
        for (const [name, value] of [["16:9", 16 / 9], ["16:10", 1.6], ["21:9", 2.37], ["32:9", 32 / 9]])
            if (Math.abs(r - value) / value < 0.03)
                return name;
        return "Other";
    }
    function nameOf(w, h) {
        const names = { "1280x720": "HD", "1920x1080": "Full HD", "2560x1440": "QHD", "3200x1800": "QHD+", "3840x2160": "4K",
            "5120x2880": "5K", "1920x1200": "WUXGA", "2560x1600": "WQXGA", "3840x2400": "4K+", "2560x1080": "UW Full HD",
            "3440x1440": "UW QHD", "3840x1600": "UW QHD+", "5120x2160": "UW 5K", "3840x1080": "Double Full HD",
            "5120x1440": "Double QHD" };
        const size = w + " x " + h;
        return names[w + "x" + h] ? names[w + "x" + h] + "  (" + size + ")" : size;
    }
    // Hyprland takes a scaling only when it gives whole pixels.
    function scalesFor(w, h) {
        return [1, 1.25, 1.333333, 1.5, 1.666667, 1.75, 2].filter(s => {
            const k = Math.round(s * 120);
            return (w * 120) % k === 0 && (h * 120) % k === 0 && w / s >= 1024;
        });
    }

    function set(name, c) {
        Quickshell.execDetached(["hyprctl", "eval", "hl.monitor({ output = '" + name + "', mode = '" + c.w + "x" + c.h + "@" + c.rate
            + "', position = 'auto', scale = " + c.scale + " })"]);
        later.restart();
    }
    function key(monitor) { return monitor.description || monitor.name; }

    // Try a choice; it is undone unless keep() follows.
    function change(monitor, choice) {
        if (pending)
            return;
        const before = { w: monitor.width, h: monitor.height, rate: monitor.refreshRate.toFixed(2), scale: monitor.scale };
        pending = { name: monitor.name, key: key(monitor), before: before, after: choice };
        left = 15;
        set(monitor.name, choice);
    }
    function keep() {
        const all = Object.assign({}, Settings.screenModes);
        all[pending.key] = pending.after;
        Settings.screenModes = all;
        pending = null;
    }
    function undo() {
        set(pending.name, pending.before);
        pending = null;
    }
    // What was kept, again after a start or a reload.
    function restore() { wanted = true; refresh(); }
    property bool wanted: false

    Timer {
        running: root.pending !== null
        repeat: true
        interval: 1000
        onTriggered: {
            root.left -= 1;
            if (root.left <= 0)
                root.undo();
        }
    }
    Timer { id: later; interval: 900; onTriggered: root.refresh() }

    Process {
        id: list
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (!root.wanted)
                    return;
                root.wanted = false;
                for (const m of root.monitors) {
                    const c = Settings.screenModes[root.key(m)];
                    if (c && root.modesOf(m).some(x => x.w === c.w && x.h === c.h))
                        root.set(m.name, c);
                }
            }
        }
    }
}
