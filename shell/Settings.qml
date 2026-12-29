// The choices made in the settings panel, kept in ~/.config/avola/shell.json.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool ready: false
    property alias position: data.position      // "float" or "attach", all bars
    property alias windowHalo: data.windowHalo
    property alias animations: data.animations
    property alias roundness: data.roundness    // 0 (square) to 100 (round)
    property alias barText: data.barText        // "theme" or "partner"
    property alias partner: data.partner
    property alias pinned: data.pinned
    property alias dnd: data.dnd                // do not disturb
    property alias lockAfter: data.lockAfter    // minutes without input, 0 = never
    property alias sleepAfter: data.sleepAfter

    property alias haloBar: data.haloBar        // 0 to 100, 50 is the standard
    property alias haloSide: data.haloSide      // dock and side panels
    property alias haloWindow: data.haloWindow
    property alias haloTogether: data.haloTogether
    property alias border: data.border          // window line, 0 to 6
    property alias tiling: data.tiling
    property alias titleBars: data.titleBars    // buttons on every window
    property alias buttonSize: data.buttonSize  // icons, share of the bar height
    property alias sidePanels: data.sidePanels  // the switch over all four
    property alias screens: data.screens        // "main" or "all"
    property alias otherBars: data.otherBars    // "same" or "own"
    property alias openApps: data.openApps      // "all" or "workspace"
    property alias clockLines: data.clockLines
    property alias city: data.city              // [name, latitude, longitude]
    property alias caffeineTimes: data.caffeineTimes    // minutes
    property alias caffeineScreen: data.caffeineScreen  // "on", "off" or "saver"
    property alias caffeineAfter: data.caffeineAfter    // minutes

    property alias mode: data.mode              // "dark" or "light"
    property alias surface: data.surface        // background colour
    property alias accent: data.accent
    property alias transparency: data.transparency      // bars and pop-ups, 0 to 100
    property alias seeActive: data.seeActive            // the window in use, 0 to 90
    property alias seeInactive: data.seeInactive        // all others, 0 to 90
    property alias blur: data.blur
    property alias wallpaper: data.wallpaper    // "shockwave", "eclipse", "pulsar" or "own"
    property alias wallpaperFolder: data.wallpaperFolder
    property alias slideMinutes: data.slideMinutes
    property alias watch: data.watch
    property alias watchStyle: data.watchStyle
    property alias watchStars: data.watchStars
    property alias watchSeconds: data.watchSeconds
    property alias pointerShape: data.pointerShape
    property alias pointerBusy: data.pointerBusy
    property alias pointerSize: data.pointerSize
    property alias sounds: data.sounds
    property alias screenModes: data.screenModes        // screen -> chosen mode and scale

    readonly property string dir: Quickshell.env("HOME") + "/.config/avola"

    // Where the applets and bars are. "main" is the first screen, "other" the rest.
    readonly property var applets: [
        ["menu", "Avola menu"], ["clock", "Clock"], ["weather", "Weather"],
        ["terminals", "Terminals"], ["meters", "Meters"], ["plug", "PLUG"]
    ]
    readonly property var zoneNames: ({ top: "Top bar", dock: "Dock", p1: "Panel 1", p2: "Panel 2", p3: "Panel 3", p4: "Panel 4" })

    function defaults() {
        const panel = name => ({ on: false, hide: "covered", size: 40, apps: [], name: name });
        return {
            at: { menu: "top", clock: "top", weather: "top", terminals: "top", meters: "top", plug: "top" },
            zones: {
                top: { on: true, hide: "always", size: 32, apps: [] },
                dock: { on: true, hide: "covered", size: 46, apps: [] },
                p1: panel("Panel 1"), p2: panel("Panel 2"), p3: panel("Panel 3"), p4: panel("Panel 4")
            }
        };
    }
    function filled(raw) {
        const out = defaults();
        if (raw?.at)
            out.at = JSON.parse(JSON.stringify(raw.at));
        for (const z in out.zones)
            Object.assign(out.zones[z], JSON.parse(JSON.stringify(raw?.zones?.[z] ?? {})));
        return out;
    }
    readonly property var main: filled(data.layoutMain)
    readonly property var other: otherBars === "own" && data.layoutOther ? filled(data.layoutOther) : main

    function isMain(screen) { return screen === Quickshell.screens[0]; }
    function layoutFor(screen) { return isMain(screen) ? main : other; }
    function barsOn(screen) { return screens === "all" || isMain(screen); }

    // Change one layout: the function gets a copy to work on.
    function edit(key, change) {
        const copy = filled(key === "main" ? data.layoutMain : (data.layoutOther ?? data.layoutMain));
        change(copy);
        if (key === "main") {
            data.layoutMain = copy;
        } else {
            data.otherBars = "own";
            data.screens = "all";
            data.layoutOther = copy;
        }
    }
    // One place for each applet. Returns where it was before.
    function place(key, applet, zone) {
        let before = "";
        edit(key, l => {
            before = l.at[applet] ?? "";
            if (before === zone) {
                if (applet !== "menu")
                    delete l.at[applet];
            } else {
                l.at[applet] = zone;
                l.zones[zone].on = true;
                if (zone.startsWith("p"))
                    data.sidePanels = true;
            }
        });
        return before;
    }
    function isPlaced(applet) { return main.at[applet] !== undefined || other.at[applet] !== undefined; }

    function setHalo(which, value) {
        if (haloTogether || which === "bar") data.haloBar = value;
        if (haloTogether || which === "side") data.haloSide = value;
        if (haloTogether || which === "window") data.haloWindow = value;
    }

    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: file.path = root.dir + "/shell.json"
    }

    FileView {
        id: file
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            // First start: write the standard choices.
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            root.ready = true;
        }

        JsonAdapter {
            id: data
            property string mode: "dark"
            property string surface: "black"
            property string accent: "red"
            property int transparency: 20
            property int seeActive: 0
            property int seeInactive: 0
            property bool blur: true
            property string wallpaper: "shockwave"
            property string wallpaperFolder: ""
            property int slideMinutes: 10
            property bool watch: true
            property string watchStyle: "hands"
            property bool watchStars: true
            property bool watchSeconds: false
            property string pointerShape: "classic"
            property string pointerBusy: "pulsar"
            property int pointerSize: 24
            property bool sounds: true
            property var screenModes: ({})
            property string position: "float"
            property bool windowHalo: false
            property bool animations: true
            property int roundness: 100
            property string barText: "theme"
            property int partner: 0
            property var pinned: ["kitty", "org.gnome.Nautilus", "org.mozilla.firefox"]
            property bool dnd: false
            property int lockAfter: 10
            property int sleepAfter: 30
            property int haloBar: 50
            property int haloSide: 50
            property int haloWindow: 50
            property bool haloTogether: true
            property int border: 2
            property bool tiling: true
            property bool titleBars: false
            property int buttonSize: 60
            property bool sidePanels: true
            property string screens: "main"
            property string otherBars: "same"
            property string openApps: "all"
            property int clockLines: 2
            property var city: ["Wien", 48.21, 16.37]
            property var caffeineTimes: [120, 240, 480]
            property string caffeineScreen: "on"
            property int caffeineAfter: 10
            property var layoutMain: null
            property var layoutOther: null
        }
    }
}
