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
    property string refused: ""     // the size a screen did not take
    property bool verify: false

    function refresh() { list.running = true; }

    function modesOf(monitor) {
        return (monitor?.availableModes ?? []).map(text => {
            const m = text.match(/^(\d+)x(\d+)@([\d.]+)/);
            return m ? { w: Number(m[1]), h: Number(m[2]), rate: Number(m[3]) } : null;
        }).filter(m => m);
    }
    // Common sizes of a shape such as "4:3". The biggest one that fits the screen is always there.
    // own: the screen does not list this size; it is tried and undone if nothing comes of it.
    readonly property var known: ({
        "16:9": [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440], [3200, 1800], [3840, 2160], [5120, 2880]],
        "16:10": [[1280, 800], [1440, 900], [1680, 1050], [1920, 1200], [2560, 1600], [2880, 1800], [3840, 2400]],
        "21:9": [[2560, 1080], [3440, 1440], [3840, 1600], [5120, 2160]],
        "32:9": [[2560, 720], [3840, 1080], [5120, 1440], [7680, 2160]],
        "4:3": [[1024, 768], [1280, 960], [1400, 1050], [1600, 1200], [2048, 1536], [2880, 2160]],
        "5:4": [[1280, 1024], [1600, 1280], [2560, 2048]],
        "3:2": [[1440, 960], [1920, 1280], [2160, 1440], [2256, 1504], [2880, 1920], [3240, 2160]]
    })
    function ratioOf(shape) {
        if (shape === "21:9")
            return 2.37;        // what is sold as 21:9 is 64:27 or 43:18
        const [w, h] = shape.split(":").map(Number);
        return w / h;
    }
    function sizesFor(monitor, shape) {
        const modes = modesOf(monitor), ratio = ratioOf(shape), found = ({});
        const fits = (w, h) => Math.abs(w / h - ratio) / ratio < 0.03;
        for (const m of modes)
            if (fits(m.w, m.h))
                found[m.w + "x" + m.h] = { w: m.w, h: m.h, own: false };
        const maxW = Math.max(...modes.map(m => m.w)), maxH = Math.max(...modes.map(m => m.h));
        const add = (w, h) => {
            if (w <= maxW && h <= maxH && h >= 480 && !found[w + "x" + h])
                found[w + "x" + h] = { w: w, h: h, own: true };
        };
        if (modes.length > 0) {
            for (const [w, h] of known[shape] ?? [768, 1080, 1440, 2160].map(h => [Math.round(h * ratio / 8) * 8, h]))
                add(w, h);
            if (Object.keys(found).length === 0)
                add(Math.floor(Math.min(maxW, maxH * ratio) / 8) * 8, Math.floor(Math.min(maxH, maxW / ratio) / 2) * 2);
        }
        return Object.values(found).sort((a, b) => b.w * b.h - a.w * a.h).slice(0, 8);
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

    // The room a screen takes on the desk of windows.
    function area(m, c) {
        const side = (m.transform ?? 0) % 2 === 1;
        const w = Math.round((c?.w ?? m.width) / (c?.scale ?? m.scale)), h = Math.round((c?.h ?? m.height) / (c?.scale ?? m.scale));
        return { x: m.x, y: m.y, w: side ? h : w, h: side ? w : h };
    }
    // Where a screen goes when its size or scaling changes: it stays on the same side of its
    // neighbour, and edges that were level stay level. ("auto" would always mean: to the right.)
    function placeFor(m, c) {
        const old = area(m), now = area(m, c);
        const others = monitors.filter(o => o.name !== m.name && !o.disabled).map(o => area(o));
        const gap = o => Math.max(o.x - old.x - old.w, old.x - o.x - o.w, o.y - old.y - old.h, old.y - o.y - o.h);
        const o = others.sort((a, b) => Math.abs(gap(a)) - Math.abs(gap(b)))[0];
        if (!o)
            return [old.x, old.y];
        const level = (from, size, next, start, room) => {
            const place = Math.abs(from + size - start - room) <= 2 ? start + room - next
                : Math.abs(from - start) <= 2 ? start : Math.round(from + (size - next) / 2);
            // They must still touch, or the pointer cannot cross.
            return Math.max(start - next + 50, Math.min(start + room - 50, place));
        };
        if (old.x + old.w <= o.x + 2)
            return [o.x - now.w, level(old.y, old.h, now.h, o.y, o.h)];
        if (old.x >= o.x + o.w - 2)
            return [o.x + o.w, level(old.y, old.h, now.h, o.y, o.h)];
        if (old.y + old.h <= o.y + 2)
            return [level(old.x, old.w, now.w, o.x, o.w), o.y - now.h];
        if (old.y >= o.y + o.h - 2)
            return [level(old.x, old.w, now.w, o.x, o.w), o.y + o.h];
        return [old.x, old.y];
    }

    function rule(name, c, place) {
        return "hl.monitor({ output = '" + name + "', mode = '" + c.w + "x" + c.h + "@" + c.rate
            + "', position = '" + (place ? place.join("x") : "auto") + "', scale = " + c.scale + " })";
    }
    // pinned: screens that must stay where they are. One without a fixed place would be moved
    // out of the way by Hyprland, and left and right could change places.
    function set(name, c, pinned) {
        const m = monitors.find(m => m.name === name);
        const rules = (pinned ?? []).filter(o => o.name !== name && !o.disabled).map(o => rule(o.name, now(o), [o.x, o.y]));
        rules.push(rule(name, c, c.x !== undefined ? [c.x, c.y] : m ? placeFor(m, c) : null));
        Quickshell.execDetached(["hyprctl", "eval", rules.join(" ")]);
        later.restart();
    }
    function now(m) { return { w: m.width, h: m.height, rate: m.refreshRate.toFixed(2), scale: m.scale, x: m.x, y: m.y }; }
    function key(monitor) { return monitor.description || monitor.name; }

    // Try a choice; it is undone unless keep() follows.
    function change(monitor, choice) {
        if (pending)
            return;
        const place = placeFor(monitor, choice);
        const after = Object.assign({}, choice, { x: place[0], y: place[1] });
        pending = { name: monitor.name, key: key(monitor), before: now(monitor), after: after };
        left = 15;
        refused = "";
        set(monitor.name, after, monitors);
    }
    function keep() {
        const all = Object.assign({}, Settings.screenModes);
        // The neighbours too: a place only means something next to theirs.
        for (const m of monitors)
            if (m.name !== pending.name && !m.disabled)
                all[key(m)] = Object.assign(now(m), { own: !modesOf(m).some(x => x.w === m.width && x.h === m.height) });
        all[pending.key] = pending.after;
        Settings.screenModes = all;
        pending = null;
    }
    function undo() {
        set(pending.name, pending.before, monitors);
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
            if (root.left === 11) {
                root.verify = true;
                root.refresh();
            }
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
                if (root.verify) {
                    root.verify = false;
                    const m = root.monitors.find(m => m.name === root.pending?.name);
                    if (m && (m.width !== root.pending.after.w || m.height !== root.pending.after.h)) {
                        root.refused = root.pending.after.w + " x " + root.pending.after.h;
                        root.undo();
                    }
                }
                if (!root.wanted)
                    return;
                root.wanted = false;
                for (const m of root.monitors) {
                    const c = Settings.screenModes[root.key(m)];
                    if (c && (c.own || root.modesOf(m).some(x => x.w === c.w && x.h === c.h)))
                        root.set(m.name, c, c.x === undefined ? root.monitors.filter(o => !Settings.screenModes[root.key(o)]) : []);
                }
            }
        }
    }
}
