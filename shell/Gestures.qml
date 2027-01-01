// What the fingers on the touchpad start. Hyprland knows the gestures, this hands them over.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var moves: ({ side: L.t("Left or right"), up: L.t("Up"), down: L.t("Down"), pinch: L.t("Pinch or spread") })
    readonly property var names: ({ ws: L.t("Next workspace"), carry: L.t("Take the window to the next workspace"), apps: L.t("App finder"),
        menu: L.t("Avola menu"), max: L.t("Maximize or back"), min: L.t("Minimize"), close: L.t("Close the window"), zoom: L.t("Zoom the screen"),
        term: L.t("Terminal"), shot: L.t("Screenshot"), calendar: L.t("Clock and calendar"), play: L.t("Play or pause"), lock: L.t("Lock the screen"), none: L.t("Nothing") })
    // What makes sense for which movement.
    readonly property var fits: ({
        side: ["ws", "carry", "none"],
        up: ["apps", "menu", "max", "term", "shot", "calendar", "play", "lock", "none"],
        down: ["max", "min", "close", "term", "shot", "calendar", "play", "lock", "none"],
        pinch: ["zoom", "apps", "menu", "max", "close", "none"]
    })
    readonly property var avola: ({ "3side": "ws", "3up": "apps", "3down": "max", "3pinch": "zoom",
        "4side": "carry", "4up": "menu", "4down": "min", "4pinch": "none" })

    function of(fingers, move) {
        const own = Settings.gestures[fingers + move];
        return own && fits[move].includes(own) ? own : avola[fingers + move];
    }
    function choose(fingers, move, action) { Settings.gestures = Object.assign({}, Settings.gestures, { [fingers + move]: action }); }
    function reset() { Settings.gestures = {}; }

    // Those Hyprland does by itself; the others come back to the shell.
    readonly property var direct: ({
        max: "hl.dsp.window.fullscreen({ mode = 'maximized', action = 'toggle' })",
        min: "hl.dsp.window.move({ workspace = 'special:minimized', follow = false })",
        close: "hl.dsp.window.close()"
    })
    function rules(fingers, move) {
        const action = of(fingers, move);
        const start = (direction, what) => "{ fingers = " + fingers + ", direction = '" + direction + "', " + what + ", disable_inhibit = true }";   // also in a virtual machine's window
        const call = command => "action = function() hl.dispatch(" + command + ") end";
        if (action === "none")
            return [];
        if (action === "ws")        // follows the fingers, also to an empty one
            return [start("horizontal", "action = 'workspace'")];
        if (action === "carry")
            return [["left", "r+1"], ["right", "r-1"]].map(([d, to]) => start(d, call("hl.dsp.window.move({ workspace = '" + to + "', follow = true })")));
        if (action === "zoom")
            return [start("pinch", "action = 'cursor_zoom', zoom_level = 1, mode = 'live'")];
        return [start(move, call(direct[action] ?? "hl.dsp.exec_cmd('quickshell ipc -p " + Quickshell.shellPath("").replace(/\/$/, "") + " call gestures run " + action + "')"))];
    }
    function apply() { later.restart(); }
    Timer {
        id: later
        interval: 150
        onTriggered: {
            const lua = ["hl.config({ gestures = { workspace_swipe_use_r = true } })"];
            // Ours away first: Hyprland refuses a second gesture for the same movement. Hyprland itself
            // keeps the list: it outlives the shell, and a reload clears it together with the gestures.
            lua.push("for _, g in ipairs(avola_gestures or {}) do hl.gesture({ fingers = g[1], direction = g[2], action = 'unset', disable_inhibit = true }) end",
                "avola_gestures = {}",
                "local function add(g) hl.gesture(g); table.insert(avola_gestures, { g.fingers, g.direction }) end");
            if (Settings.gesturesOn)
                for (const fingers of [3, 4])
                    for (const move in root.moves)
                        for (const rule of root.rules(fingers, move))
                            lua.push("add(" + rule + ")");
            hand.exec(["hyprctl", "eval", lua.join("\n")]);
        }
    }
    // What Hyprland said, for the image's test.
    property string answer: ""
    Process {
        id: hand
        stdout: StdioCollector { onStreamFinished: root.answer = text.trim() }
    }

    function play() {
        if (Player.current?.canTogglePlaying)
            Player.current.togglePlaying();
    }
}
