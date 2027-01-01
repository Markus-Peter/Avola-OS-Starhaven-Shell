// PLUG, "Pause Lovely Uplinks Globally": which app may go online. Everything shown
// comes from `app-plug status --json`, every change is an `app-plug` command.
// Cutting is one click, letting back in two; an app that was never online before
// needs the administrator's password.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var st: null
    property string message: ""
    property string category: ""        // the one opened from the strip, "" = all
    property bool watching: false       // the pop-up is open
    property string armed: ""

    readonly property bool off: !st || !!st.off
    readonly property bool paused: !!st?.paused
    readonly property var waiting: st?.waiting ?? []
    readonly property var names: ({ ai: L.t("AI"), web: L.t("Web browsers"), office: L.t("Office"), mail: L.t("Mail and chat"), system: L.t("System"),
        games: L.t("Games"), other: L.t("Other apps"), devices: L.t("Devices") })
    readonly property var categories: (st?.categories ?? []).map(c => Object.assign({}, c, { name: names[c.id] ?? c.id }))
    readonly property int plugged: categories.reduce((n, c) => n + online(c), 0)
    readonly property int total: categories.reduce((n, c) => n + (c.apps ?? []).length, 0)

    function online(c) { return (c.apps ?? []).filter(a => a.on && !paused).length; }

    function bytes(value, perSecond) {
        if (value === undefined || value === null || isNaN(value))
            return "\u2013";
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (value >= 1000 && i < units.length - 1) {
            value /= 1000;
            i++;
        }
        return (value >= 100 || i === 0 ? Math.round(value) : value.toFixed(1)) + " " + units[i] + (perSecond ? "/s" : "");
    }

    // Letting back in: the first click turns red, the second within 4 seconds does it.
    function twice(key, command) {
        if (armed !== key) {
            armed = key;
            disarm.restart();
            return;
        }
        armed = "";
        act(command);
    }
    Timer { id: disarm; interval: 4000; onTriggered: root.armed = "" }

    function setApp(id, on) { on ? twice("app:" + id, ["app", id, "plug"]) : act(["app", id, "unplug"]); }
    function setCategory(id, on) { on ? twice("cat:" + id, ["category", id, "plug"]) : act(["category", id, "unplug"]); }
    function setAll(unplug) { unplug ? act(["all", "unplug"]) : twice("all", ["all", "plug"]); }
    function answer(id, how) { act(["answer", id, how]); }      // allow, once, block
    function setDevice(id, on) { act(["device", id, on ? "on" : "off"]); }
    function switchOn() { act(["on"]); }
    function openWindow() {
        Apps.run("io.github.markuspeter.Plug", ["app-plug", "window"].concat(category ? ["--page", "category:" + category] : []));
    }

    // Each change runs on its own: one may wait for a password.
    Component {
        id: change
        Process {
            id: process
            running: true
            stderr: StdioCollector { id: problems }
            onExited: code => {
                const said = problems.text.trim().split("\n").pop();
                root.message = code === 0 ? "" : said || L.t("That did not work.");
                root.refresh();
                process.destroy();
            }
        }
    }
    function act(command) { change.createObject(root, { command: ["app-plug"].concat(command) }); }

    function refresh() {
        if (!status.running)
            status.running = true;
    }
    Process {
        id: status
        // Asking Bluetooth and the sound system costs more than the rest: only while open.
        readonly property bool light: !root.watching && root.st !== null
        command: ["app-plug", "status", "--json"].concat(light ? ["--light"] : [])
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const now = JSON.parse(text);
                    const before = root.st?.categories?.find(c => c.devices);
                    for (const c of now.categories)
                        if (c.devices && (c.items ?? []).length === 0 && before)
                            c.items = before.items;
                    root.st = now;
                } catch (e) {
                    root.message = L.t("PLUG does not answer.");
                }
            }
        }
    }
    // Closed, only the engine's stamp is read: a tiny call that says whether anything changed.
    property string stamp: ""
    property int quiet: 0
    Process {
        id: peek
        command: ["busctl", "--system", "--timeout=5", "call", "io.github.markuspeter.Plug1", "/io/github/markuspeter/Plug1",
            "io.github.markuspeter.Plug1", "Stamp"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text === root.stamp && ++root.quiet < 6)
                    return;
                root.stamp = text;
                root.quiet = 0;
                root.refresh();
            }
        }
        stderr: StdioCollector {}
    }
    onWatchingChanged: if (watching) refresh()
    Timer {
        running: root.watching || Settings.isPlaced("plug")
        repeat: true
        triggeredOnStart: true
        interval: root.watching ? 2000 : 10000
        onTriggered: root.watching || !root.st ? root.refresh() : peek.running = true
    }
}
