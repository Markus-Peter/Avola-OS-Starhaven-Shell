// The choices made in the settings panel, kept in ~/.config/avola/shell.json.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool ready: false
    property alias arrangement: data.arrangement    // "top" (bar and dock) or "bottom" (one panel)
    readonly property bool bottom: arrangement === "bottom"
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

    property alias haloBar: data.haloBar        // -100 (shadow) to 100 (halo), 0 is flat
    property alias haloSide: data.haloSide      // dock and side panels
    property alias haloWindow: data.haloWindow
    property alias haloReach: data.haloReach    // 0 to 100, 100 is 7.5 mm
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
    property alias pinnedCards: data.pinnedCards        // cards whose pin is on
    property alias worldView: data.worldView    // 1 orbit, 2 map, 3 watches
    property alias worldStyle: data.worldStyle  // "soft" or "glow"
    property alias worldClocks: data.worldClocks        // "name|country|latitude|longitude|time zone"
    property alias pulseDetail: data.pulseDetail        // the card of PULSE that shows more
    property alias city: data.city              // [name, latitude, longitude]
    property alias caffeineTimes: data.caffeineTimes    // minutes
    property alias caffeineScreen: data.caffeineScreen  // "on", "off" or "saver"
    property alias caffeineAfter: data.caffeineAfter    // minutes

    property alias theme: data.theme            // its folder's name
    property alias themeChoices: data.themeChoices      // theme -> colours and picture chosen there
    property alias motion: data.motion          // moving pictures
    property alias mode: data.mode              // "dark" or "light"
    property alias surface: data.surface        // background colour
    property alias accent: data.accent
    property alias transparency: data.transparency      // bars and pop-ups, 0 to 100
    property alias seeActive: data.seeActive            // the window in use, 0 to 90
    property alias seeInactive: data.seeInactive        // all others, 0 to 90
    property alias blur: data.blur
    property alias wallpaper: data.wallpaper    // one of the theme's, "bing" or "own"
    property alias wallpaperFolder: data.wallpaperFolder
    property alias wallpaperFile: data.wallpaperFile
    property alias ownShow: data.ownShow        // "one" picture or "slides"
    property alias bingShow: data.bingShow      // "today" or "slides"
    property alias slideOrder: data.slideOrder  // "name" or "shuffle"
    property alias slideMinutes: data.slideMinutes
    property alias watch: data.watch
    property alias watchStyle: data.watchStyle
    property alias watchStars: data.watchStars
    property alias watchSeconds: data.watchSeconds
    property alias pointerShape: data.pointerShape
    property alias pointerBusy: data.pointerBusy
    property alias pointerSize: data.pointerSize
    property alias sounds: data.sounds
    property alias welcome: data.welcome        // the tour opens at every login
    property alias screenModes: data.screenModes        // screen -> chosen mode, scale and place
    property alias mainScreen: data.mainScreen          // the one with the star, "" is the first

    // The page "System".
    property alias hour12: data.hour12
    readonly property string timeFormat: hour12 ? "h:mm AP" : "HH:mm"
    property alias kbLayout: data.kbLayout      // "de" or "de:nodeadkeys"; "" leaves it to hyprland.lua
    property alias kbSecond: data.kbSecond
    property alias kbRate: data.kbRate          // per second
    property alias keyLight: data.keyLight      // light under the keys, -1: never chosen
    property alias kbDelay: data.kbDelay        // milliseconds
    property alias mouseSpeed: data.mouseSpeed  // 0 to 100, 50 is Hyprland's own
    property alias mouseNatural: data.mouseNatural
    property alias touchSpeed: data.touchSpeed
    property alias touchNatural: data.touchNatural
    property alias touchTap: data.touchTap
    property alias touchTyping: data.touchTyping
    property alias gesturesOn: data.gesturesOn
    property alias gestures: data.gestures              // what you changed: "3up" -> an action of Gestures
    property alias workspacesOwn: data.workspacesOwn    // each screen has its own ones
    property alias screenSlots: data.screenSlots        // screen -> its block of ten numbers
    property alias workspaces: data.workspaces          // how many the bar always shows, 1 to 10
    property alias night: data.night            // "off", "sun", "own" or "always"
    property alias nightFrom: data.nightFrom    // minutes of the day
    property alias nightTo: data.nightTo
    property alias nightWarmth: data.nightWarmth

    readonly property string dir: Quickshell.env("HOME") + "/.config/avola"

    // Where the applets and bars are. "main" is the first screen, "other" the rest.
    readonly property var applets: [
        ["menu", L.t("Avola menu")], ["clock", L.t("Clock")], ["weather", L.t("Weather")],
        ["terminals", L.t("Terminals")], ["meters", L.t("Meters")], ["plug", "PLUG"]
    ]
    readonly property var zoneNames: ({ top: L.t("Top bar"), dock: bottom ? L.t("Bottom panel") : L.t("Dock"), p1: L.t("Panel 1"), p2: L.t("Panel 2"), p3: L.t("Panel 3"), p4: L.t("Panel 4") })

    function defaults() {
        const panel = name => ({ on: false, hide: "covered", size: 40, apps: [], name: name });
        // The bottom panel holds everything, a slim bar at the top the clock, weather and terminals.
        if (bottom)
            return {
                at: { menu: "dock", clock: "top", weather: "top", terminals: "top", meters: "dock", plug: "dock" },
                zones: {
                    top: { on: true, hide: "always", size: 28, apps: [] },
                    dock: { on: true, hide: "always", size: 40, apps: [] },
                    p1: panel("Panel 1"), p2: panel("Panel 2"), p3: panel("Panel 3"), p4: panel("Panel 4")
                }
            };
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
    // Each arrangement keeps its own places and sizes. The first time at the bottom,
    // the side panels come along as they are.
    function current(top, low) {
        if (!bottom)
            return filled(top);
        if (low || !top)
            return filled(low);
        const out = defaults();
        for (const z of ["p1", "p2", "p3", "p4"])
            Object.assign(out.zones[z], JSON.parse(JSON.stringify(top.zones?.[z] ?? {})));
        for (const a of applets.map(a => a[0])) {
            const place = top.at?.[a];
            if (place === undefined)
                delete out.at[a];
            else if (place.startsWith("p"))
                out.at[a] = place;
        }
        return out;
    }
    readonly property var main: current(data.layoutMain, data.bottomMain)
    readonly property var other: otherBars === "own" && (bottom ? data.bottomOther : data.layoutOther)
        ? current(data.layoutOther, data.bottomOther) : main

    property string mainName: ""        // the socket of the chosen main screen, from Screens
    function isMain(screen) {
        return Quickshell.screens.some(s => s.name === mainName) ? screen?.name === mainName : screen === Quickshell.screens[0];
    }
    function layoutFor(screen) { return isMain(screen) ? main : other; }
    function barsOn(screen) { return screens === "all" || isMain(screen); }

    // Change one layout: the function gets a copy to work on.
    function edit(key, change) {
        const copy = JSON.parse(JSON.stringify(key === "main" ? main
            : current(data.layoutOther ?? data.layoutMain, data.bottomOther ?? data.bottomMain)));
        change(copy);
        if (key === "main") {
            data[bottom ? "bottomMain" : "layoutMain"] = copy;
        } else {
            data.otherBars = "own";
            data.screens = "all";
            data[bottom ? "bottomOther" : "layoutOther"] = copy;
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

    Timer { id: save; interval: 60; onTriggered: { own.restart(); file.writeAdapter(); } }
    // Our own writing is not news: reading it back would undo a choice made in that very moment.
    Timer { id: own; interval: 700 }
    // The system's keyboard, chosen in the installer.
    readonly property string kbSystem: kbSystems[0]
    // It can be two at once: English and Russian.
    readonly property var kbSystems: {
        const words = what => (keyboardFile.text().match(new RegExp('"Xkb' + what + '"\\s+"([^"]*)')) ?? ["", ""])[1].split(",");
        const variants = words("Variant");
        return words("Layout").map((layout, i) => (layout || "de") + (variants[i] ? ":" + variants[i] : ""));
    }
    FileView {
        id: keyboardFile
        path: "/etc/X11/xorg.conf.d/00-keyboard.conf"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }
    FileView {
        id: file
        printErrors: false
        watchChanges: true
        // After a save in the background, Quickshell reads the saved text back into the choices
        // and undoes one made meanwhile. Saving in one go (a few kilobytes) leaves no meanwhile.
        blockWrites: true
        // Choices made together are saved together; until then the file on the disk is the older one.
        onFileChanged: if (!save.running && !own.running) reload()
        onSaved: own.restart()
        onAdapterUpdated: save.restart()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            // First start: write the standard choices.
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            root.ready = true;
        }

        JsonAdapter {
            id: data
            property string theme: "supernova"
            property var themeChoices: ({})
            property bool motion: true
            property string mode: "dark"
            property string surface: "black"
            property string accent: "red"
            property int transparency: 20
            property int seeActive: 0
            property int seeInactive: 0
            property bool blur: true
            property string wallpaper: "shockwave"
            property string wallpaperFolder: ""
            property string wallpaperFile: ""
            property string ownShow: "one"
            property string bingShow: "today"
            property string slideOrder: "shuffle"
            property int slideMinutes: 30
            property bool watch: true
            property string watchStyle: "hands"
            property bool watchStars: true
            property bool watchSeconds: false
            property string pointerShape: "classic"
            property string pointerBusy: "pulsar"
            property int pointerSize: 24
            property bool sounds: true
            property bool welcome: true
            property var screenModes: ({})
            property string mainScreen: ""
            property string arrangement: "top"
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
            property int haloReach: 35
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
            property var pinnedCards: []
            property int worldView: 1
            property string worldStyle: "soft"
            property var worldClocks: ["Vienna|Austria|48.21|16.37|Europe/Vienna", "New York|United States|40.71|-74.01|America/New_York", "Tokyo|Japan|35.68|139.69|Asia/Tokyo"]
            property string pulseDetail: ""
            property var city: ["Wien", 48.21, 16.37]
            property var caffeineTimes: [120, 240, 480]
            property string caffeineScreen: "on"
            property int caffeineAfter: 10
            property bool hour12: false
            property string kbLayout: ""
            property string kbSecond: ""
            property int kbRate: 25
            property int kbDelay: 600
            property int keyLight: -1
            property int mouseSpeed: 50
            property bool mouseNatural: false
            property int touchSpeed: 50
            property bool touchNatural: true
            property bool touchTap: true
            property bool touchTyping: true
            property bool gesturesOn: true
            property var gestures: ({})
            property int workspaces: 4
            property bool workspacesOwn: false
            property var screenSlots: ({})
            property string night: "off"
            property int nightFrom: 1260
            property int nightTo: 420
            property int nightWarmth: 40
            property var layoutMain: null
            property var layoutOther: null
            property var bottomMain: null
            property var bottomOther: null
        }
    }
}
