// Screen shape, size and scaling. A change stays only when you say so.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var monitors: []       // from hyprctl
    property var pending: null      // { changed, list of { name, key, before, after } } while we ask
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

    // ---- Where the screens stand. A place is { x, y, w, h } on the desk of windows.

    function area(m, c) {
        const side = (m.transform ?? 0) % 2 === 1;
        const w = Math.round((c?.w ?? m.width) / (c?.scale ?? m.scale)), h = Math.round((c?.h ?? m.height) / (c?.scale ?? m.scale));
        return { x: c?.x ?? m.x, y: c?.y ?? m.y, w: side ? h : w, h: side ? w : h };
    }
    function gap(a, b) { return Math.max(a.x - b.x - b.w, b.x - a.x - a.w, a.y - b.y - b.h, b.y - a.y - a.h); }
    function overlap(a, b) { return gap(a, b) < -1; }
    // Side by side with an edge in common: the pointer can cross.
    function touch(a, b) {
        const across = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), down = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
        return (Math.abs(across) <= 2 && down > 20) || (Math.abs(down) <= 2 && across > 20);
    }
    // They must share a good piece of the edge.
    function shared(place, size, start, room) {
        const least = Math.min(100, size / 2, room / 2);
        return Math.round(Math.max(start - size + least, Math.min(start + room - least, place)));
    }
    // b stood next to a. Now a is at newA, and b has the size of newB: where does b go?
    // It stays on its side, and edges that were level stay level.
    function beside(a, newA, b, newB) {
        const level = (from, size, next, start, room, newStart, newRoom) =>
            Math.abs(from + size - start - room) <= 2 ? newStart + newRoom - next
            : Math.abs(from - start) <= 2 ? newStart
            : shared(newStart + (from + size / 2 - start) / room * newRoom - next / 2, next, newStart, newRoom);
        const y = () => level(b.y, b.h, newB.h, a.y, a.h, newA.y, newA.h), x = () => level(b.x, b.w, newB.w, a.x, a.w, newA.x, newA.w);
        if (b.x + b.w <= a.x + 2)
            return [newA.x - newB.w, y()];
        if (b.x >= a.x + a.w - 2)
            return [newA.x + newA.w, y()];
        if (b.y + b.h <= a.y + 2)
            return [x(), newA.y - newB.h];
        if (b.y >= a.y + a.h - 2)
            return [x(), newA.y + newA.h];
        return [b.x, b.y];
    }
    // Screen i gets another size: the places of all screens after that.
    function resized(places, i, size) {
        const out = places.map(p => Object.assign({}, p));
        out[i].w = size.w;
        out[i].h = size.h;
        if (places.length < 2)
            return out;
        const near = places.map((p, k) => k).filter(k => k !== i).sort((a, b) => Math.abs(gap(places[a], places[i])) - Math.abs(gap(places[b], places[i])))[0];
        const settled = [near];
        // Those that hang together without screen i do not move.
        for (let k = 0; k < settled.length; k++)
            places.forEach((p, n) => { if (n !== i && !settled.includes(n) && touch(p, places[settled[k]])) settled.push(n); });
        [out[i].x, out[i].y] = beside(places[near], out[near], places[i], out[i]);
        // The ones behind it follow.
        const line = [i];
        settled.push(i);
        for (let k = 0; k < line.length; k++)
            places.forEach((p, n) => {
                if (settled.includes(n) || !touch(p, places[line[k]]))
                    return;
                [out[n].x, out[n].y] = beside(places[line[k]], out[line[k]], p, out[n]);
                settled.push(n);
                line.push(n);
            });
        return out;
    }
    // The nearest good place for screen i: at the side of another one, over none.
    function snapped(places, i) {
        const me = places[i], near = 120;
        const level = (from, size, start, room) => [start + room - size, start, start + (room - size) / 2].find(g => Math.abs(from - g) < near)
            ?? shared(from, size, start, room);
        let best = null;
        places.forEach((o, n) => {
            if (n === i)
                return;
            const x = Math.round(level(me.x, me.w, o.x, o.w)), y = Math.round(level(me.y, me.h, o.y, o.h));
            for (const [px, py] of [[o.x - me.w, y], [o.x + o.w, y], [x, o.y - me.h], [x, o.y + o.h]]) {
                const there = { x: px, y: py, w: me.w, h: me.h };
                if (places.some((q, k) => k !== i && overlap(there, q)))
                    continue;
                // Measured in screens, or a wide one would rather go below than beside.
                const far = Math.hypot((px - me.x) / (me.w + o.w), (py - me.y) / (me.h + o.h));
                if (!best || far < best.far)
                    best = { far: far, place: there };
            }
        });
        return best ? best.place : me;
    }
    // No screen over another and none on its own, such as when the middle one of three was unplugged.
    function tidy(places) {
        const out = places.map(p => Object.assign({}, p)), done = [0], open = out.map((p, k) => k).slice(1);
        while (open.length > 0) {
            const clear = k => !done.some(n => overlap(out[k], out[n]));
            let next = open.find(k => clear(k) && done.some(n => touch(out[k], out[n])));
            if (next === undefined) {
                next = open[0];
                const group = done.concat([next]).map(n => out[n]);
                out[next] = snapped(group, group.length - 1);
            }
            done.push(next);
            open.splice(open.indexOf(next), 1);
        }
        return out;
    }

    // Screen i was dragged there and let go; a gap it left behind closes.
    function dropped(places, i, x, y) {
        const out = places.map(p => Object.assign({}, p));
        out[i].x = x;
        out[i].y = y;
        out[i] = snapped(out, i);
        return tidy(out);
    }

    function now(m) {
        return { w: m.width, h: m.height, rate: m.refreshRate.toFixed(2), scale: m.scale, x: m.x, y: m.y,
            own: !modesOf(m).some(x => x.w === m.width && x.h === m.height) };
    }
    // All screens in one go: one without a fixed place would be moved about by Hyprland.
    function set(list) {
        Quickshell.execDetached(["hyprctl", "eval", list.map(([name, c]) => "hl.monitor({ output = '" + name + "', mode = '"
            + c.w + "x" + c.h + "@" + c.rate + "', position = '" + c.x + "x" + c.y + "', scale = " + c.scale + " })").join(" ")]);
        later.restart();
    }
    // Two screens of the same make without a number of their own are told apart by their socket.
    function key(monitor) {
        const text = monitor.description || monitor.name;
        return monitors.filter(m => (m.description || m.name) === text).length > 1 ? text + " " + monitor.name : text;
    }
    function labelOf(monitor) { return /^(eDP|LVDS|DSI)/.test(monitor.name) ? L.t("Laptop") : monitor.model || monitor.name; }

    // ---- The main screen has the first bars. Without a choice it is the first one there is.
    readonly property string mainName: monitors.find(m => key(m) === Settings.mainScreen)?.name ?? ""
    onMainNameChanged: Settings.mainName = mainName
    function makeMain(monitor) { if (monitor) Settings.mainScreen = key(monitor); }

    // ---- A big number on every screen.
    property bool numbers: false
    function numberOf(name) { return monitors.findIndex(m => m.name === name) + 1; }
    function showNumbers() { numbers = true; count.restart(); }
    Timer { id: count; interval: 3000; onTriggered: root.numbers = false }

    // ---- Try a choice; it is undone unless keep() follows.
    function attempt(after, changed) {
        pending = { changed: changed, list: monitors.map((m, i) => ({ name: m.name, key: key(m), before: now(m), after: after[i] })) };
        left = 15;
        refused = "";
        set(pending.list.map(s => [s.name, s.after]));
    }
    function change(monitor, choice) {
        const i = monitors.findIndex(m => m.name === monitor.name);
        if (pending || i < 0)
            return;
        const places = resized(monitors.map(m => area(m)), i, area(monitor, choice));
        attempt(monitors.map((m, n) => Object.assign(now(m), n === i ? Object.assign({ own: false }, choice) : {}, { x: places[n].x, y: places[n].y })), monitor.name);
    }
    // places: one for each of the monitors, in their order.
    function arrange(places) {
        if (!pending)
            attempt(monitors.map((m, n) => Object.assign(now(m), { x: Math.round(places[n].x), y: Math.round(places[n].y) })), "");
    }
    function keep() {
        if (!pending)
            return;
        const all = Object.assign({}, Settings.screenModes);
        for (const s of pending.list)
            all[s.key] = s.after;
        Settings.screenModes = all;
        pending = null;
    }
    function undo() {
        if (!pending)
            return;
        set(pending.list.map(s => [s.name, s.before]));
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
                    const m = root.monitors.find(m => m.name === root.pending?.changed);
                    const after = root.pending?.list.find(s => s.name === m?.name)?.after;
                    if (after && (m.width !== after.w || m.height !== after.h)) {
                        root.refused = after.w + " x " + after.h;
                        root.undo();
                    }
                }
                if (!root.wanted)
                    return;
                root.wanted = false;
                if (!root.pending)
                    root.again();
            }
        }
    }
    function again() {
        const saved = monitors.map(m => {
            const c = Settings.screenModes[key(m)];
            return c && (c.own || modesOf(m).some(x => x.w === c.w && x.h === c.h)) ? c : null;
        });
        if (!saved.some(c => c))
            return;
        let places = monitors.map(m => area(m));
        // Saved by an older Avola: a size, but no place.
        saved.forEach((c, i) => { if (c && c.x === undefined) places = resized(places, i, area(monitors[i], c)); });
        places = tidy(places.map((p, i) => saved[i]?.x !== undefined ? area(monitors[i], saved[i]) : p));
        set(monitors.map((m, i) => [m.name, Object.assign(now(m), saved[i] ?? {}, { x: places[i].x, y: places[i].y })]));
    }
}
