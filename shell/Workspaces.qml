// Workspaces: shared by all screens (Hyprland's way), or each screen has its own 1 to 10.
// For its own ones a screen gets a block of ten numbers: 1 to 10, 11 to 20 and so on.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property bool own: Settings.workspacesOwn
    function slotOf(name) {
        const m = Screens.monitors.find(m => m.name === name);
        return own && m ? Settings.screenSlots[Screens.key(m)] ?? 0 : 0;
    }
    function slotOfId(id) { return own ? Math.floor((id - 1) / 10) : 0; }

    // The numbers a screen's bar shows: always the first few, more while they are in use.
    function idsFor(screen) {
        if (!screen)            // just unplugged
            return [];
        const base = slotOf(screen.name) * 10, all = Hyprland.workspaces.values;
        const mine = ws => Quickshell.screens.length < 2 || ws.monitor?.name === screen.name;
        const ids = Array.from({ length: Settings.workspaces }, (x, i) => base + i + 1).filter(id => {
            const ws = all.find(w => w.id === id);
            return ws ? mine(ws) : own || Settings.isMain(screen);
        });
        for (const ws of all)
            if (ws.id > 0 && !ids.includes(ws.id) && mine(ws) && (ws.id <= base || ws.id > base + Settings.workspaces))
                ids.push(ws.id);
        return ids.sort((a, b) => a - b);
    }
    // A guest from an unplugged screen keeps its number, with that screen's in front.
    function label(id, screen) {
        const n = own ? (id - 1) % 10 + 1 : id;
        return own && screen && slotOfId(id) !== slotOf(screen.name) ? slotOfId(id) + 1 + "\u00b7" + n : "" + n;
    }
    function beside(id, by, screen) {
        const base = slotOf(screen.name) * 10;
        return Math.max(base + 1, Math.min(base + Settings.workspaces, id + by));
    }

    function choose(own) {
        if (own)
            Settings.screenSlots = {};      // the main screen gets the first block again
        Settings.workspacesOwn = own;
    }
    // After a start, a reload, another screen or another choice.
    function apply() { later.restart(); }
    Connections {
        target: Settings
        function onWorkspacesOwnChanged() { root.apply(); }
    }
    Connections {
        target: Screens
        function onMonitorsChanged() { root.apply(); }
    }
    Timer { id: later; interval: 400; onTriggered: if (Settings.ready) look.running = true }

    Process {
        id: look
        command: ["hyprctl", "-j", "--batch", "workspaces ; monitors"]
        stdout: StdioCollector {
            onStreamFinished: {
                let now, monitors;
                try {
                    [now, monitors] = JSON.parse("[" + text.trim().replace(/\]\s*\[/, "],[") + "]");
                } catch (e) {
                    return;
                }
                const active = {};
                for (const m of monitors)
                    active[m.name] = m.activeWorkspace.id;
                root.hand(now.filter(w => w.id > 0), active, monitors.find(m => m.focused)?.name ?? "");
            }
        }
    }
    function hand(now, active, focused) {
        const monitors = Screens.monitors;
        if (monitors.length === 0)
            return;
        // Hyprland keeps our rules in a list of its own; a reload clears both.
        const lua = ["for _, r in ipairs(avola_rules or {}) do r:set_enabled(false) end", "avola_rules = {}", "avola_workspace = nil"];
        const slots = Object.assign({}, Settings.screenSlots);
        if (own) {
            const first = m => Quickshell.screens.some(s => s.name === m.name && Settings.isMain(s)) ? 0 : 1;
            for (const m of monitors.slice().sort((a, b) => first(a) - first(b)))
                if (slots[Screens.key(m)] === undefined)
                    slots[Screens.key(m)] = [...Array(99).keys()].find(n => !Object.values(slots).includes(n));
            if (JSON.stringify(slots) !== JSON.stringify(Settings.screenSlots))
                Settings.screenSlots = slots;
            lua.push("local base = {" + monitors.map(m => "['" + m.name + "'] = " + slots[Screens.key(m)] * 10).join(", ") + "}",
                "for name, from in pairs(base) do for i = 1, 10 do table.insert(avola_rules, hl.workspace_rule({ workspace = tostring(from + i), monitor = name, default = i == 1 })) end end",
                // For the keys: the third workspace is the third one of the screen in use.
                "avola_workspace = function(n) local m = hl.get_active_monitor() return n + (m and base[m.name] or 0) end");
        }
        const taken = now.map(w => w.id), moves = [];
        for (const w of now.sort((a, b) => a.id - b.id)) {
            const m = monitors.find(m => m.name === w.monitor), slot = Math.floor((w.id - 1) / 10), mine = own && m ? slots[Screens.key(m)] : 0;
            // A guest of an unplugged screen goes home by itself.
            const guest = own && Object.keys(slots).some(k => slots[k] === slot && !monitors.some(m => Screens.key(m) === k));
            if (!m || slot === mine || guest)
                continue;
            const wish = mine * 10 + (w.id - 1) % 10 + 1;
            const free = [wish].concat([...Array(10).keys()].map(n => mine * 10 + n + 1)).find(n => !taken.includes(n));
            if (free === undefined)
                continue;
            taken.push(free);
            moves.push([w.id, free, m.name]);
        }
        // Window by window: if a workspace just gets another number, the bar is not told.
        // A new workspace opens on the screen in use, so go to its screen first.
        const go = (name, id) => "hl.dispatch(hl.dsp.focus({ monitor = '" + name + "' })) hl.dispatch(hl.dsp.focus({ workspace = " + id + " }))";
        for (const [from, to, name] of moves)
            lua.push(go(name, to) + " for _, w in ipairs(hl.get_windows({ workspace = " + from
                + " })) do hl.dispatch(hl.dsp.window.move({ workspace = " + to + ", follow = false, window = w })) end");
        if (moves.length > 0) {
            // Every screen shows the same as before; the one in use comes last and keeps the focus.
            const order = monitors.filter(m => active[m.name] > 0).sort((a, b) => a.name === focused ? 1 : b.name === focused ? -1 : 0);
            lua.push(...order.map(m => go(m.name, moves.find(x => x[0] === active[m.name])?.[1] ?? active[m.name])));
        }
        give.exec(["hyprctl", "eval", lua.join("\n")]);
    }
    property string answer: ""          // what Hyprland said, for the image's test
    Process {
        id: give
        stdout: StdioCollector {
            onStreamFinished: {
                root.answer = text.trim();
                Hyprland.refreshWorkspaces();
                Hyprland.refreshMonitors();
            }
        }
    }
}
