// The Avola Starhaven shell. Started by Hyprland: quickshell -p /usr/share/avola/shell
//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    id: root

    // Which panel is open: "", "launcher" or "settings", and on which screen.
    property string open: ""
    property var openScreen: null
    // The place in the menu that opened this panel; Esc and Left lead back to it.
    property var trail: null
    onOpenChanged: if (open !== "menu" && trail?.to !== open) trail = null
    function goBack() {
        if (!trail || trail.to !== open)
            return false;
        open = "menu";
        return true;
    }
    property string settingsTab: "layout"
    property string systemPart: "time"      // the chosen part of the page "System"
    property bool fromLogo: false           // the menu opens at the logo, else in the middle
    property bool settingsWindow: false     // settings as a window of its own
    property bool settingsPinned: false
    property int hides: 0
    // The screen rests: "", "saver" (the wandering clock) or "off" (black, then switched off).
    property string resting: ""
    function rest(how) {
        console.info("rest: starts,", how);
        open = "";
        resting = how;
    }
    function wake(why) {
        const was = resting;
        if (was !== "")
            console.info("rest: ends,", why);
        resting = "";
        if (was === "off")
            screenPower("enable");
    }
    function screenPower(action) {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.dpms({ action = '" + action + "' })"]);
    }
    // Black first, so the screen looks off even where it cannot be switched off.
    Timer { running: root.resting === "off"; interval: 1500; onTriggered: root.screenPower("disable") }

    function toggleSettings(screen) {
        if (settingsWindow)
            settingsWindow = false;
        else
            toggle("settings", screen);
    }

    // Does a window on the monitor's workspace reach into this area of the screen?
    function covered(monitor, x, y, width, height) {
        const workspace = monitor?.activeWorkspace?.id;
        const left = (monitor?.x ?? 0) + x;
        const top = (monitor?.y ?? 0) + y;
        return Hyprland.toplevels.values.some(t => {
            const info = t.lastIpcObject;
            return t.workspace?.id === workspace && info?.at !== undefined
                && info.at[0] < left + width && info.at[0] + info.size[0] > left
                && info.at[1] < top + height && info.at[1] + info.size[1] > top;
        });
    }
    // Hyprland sends no event when a window is moved or resized.
    Timer {
        running: [Settings.main, Settings.other].some(l => Object.values(l.zones).some(z => z.on && z.hide === "covered"))
        repeat: true
        triggeredOnStart: true
        interval: 700
        onTriggered: Hyprland.refreshToplevels()
    }

    // Tiling off: every window floats, new ones too. Windows that floated before stay so.
    property var floatedBefore: []
    function setFloat(address, on) {
        Hyprland.dispatch("hl.dsp.window.float({ action = '" + (on ? "enable" : "disable") + "', window = 'address:0x" + address + "' })");
    }
    function ours(cls, title) { return cls !== "avola-dropdown" && title !== "Avola settings" && title !== "Welcome to Avola"; }
    function applyTiling() {
        const windows = Hyprland.toplevels.values.filter(t => ours(t.lastIpcObject?.class, t.title));
        if (!Settings.tiling) {
            floatedBefore = windows.filter(t => t.lastIpcObject?.floating).map(t => t.address);
            windows.forEach(t => setFloat(t.address, true));
            calm(windows.filter(t => !floatedBefore.includes(t.address)));
        } else {
            windows.filter(t => !floatedBefore.includes(t.address)).forEach(t => setFloat(t.address, false));
            floatedBefore = [];
        }
    }

    // New windows without tiling: none may reach under a bar or past the screen. Programs
    // remember a size from a bigger screen, or ask for the whole one.
    property var fresh: []
    function fit() {
        const windows = Hyprland.toplevels.values.filter(t => fresh.includes(t.address) && ours(t.lastIpcObject?.class, t.title));
        fresh = [];
        for (const t of windows) {
            const o = t.lastIpcObject, m = t.monitor, kept = m?.lastIpcObject?.reserved;
            if (!kept || !o?.size || !o.floating || o.fullscreen)
                continue;
            const left = m.x + kept[0] + 6, top = m.y + kept[1] + 6;
            const width = m.width / m.scale - kept[0] - kept[2] - 12, height = m.height / m.scale - kept[1] - kept[3] - 12;
            if (o.size[0] > width && o.size[1] > height) {
                calm([t]);
                continue;
            }
            const w = Math.round(Math.min(o.size[0], width)), h = Math.round(Math.min(o.size[1], height));
            const x = Math.round(Math.max(left, Math.min(o.at[0], left + width - w))), y = Math.round(Math.max(top, Math.min(o.at[1], top + height - h)));
            const window = "window = 'address:0x" + t.address + "' })";
            if (w !== o.size[0] || h !== o.size[1])
                Hyprland.dispatch("hl.dsp.window.resize({ x = " + w + ", y = " + h + ", " + window);
            if (w !== o.size[0] || h !== o.size[1] || x !== o.at[0] || y !== o.at[1])
                Hyprland.dispatch("hl.dsp.window.move({ x = " + x + ", y = " + y + ", " + window);
        }
    }
    Timer {
        id: measure
        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshToplevels();
            fitting.restart();
        }
    }
    Timer { id: fitting; interval: 100; onTriggered: root.fit() }

    // A window that filled the screen gets a normal size; each next one sits a
    // step further down and to the right.
    function calm(windows) {
        const step = ({});
        for (const t of windows) {
            const monitor = t.monitor, size = t.lastIpcObject?.size;
            if (!monitor || !size)
                continue;
            const width = monitor.width / monitor.scale, height = monitor.height / monitor.scale;
            if (size[0] < width * 0.7 && size[1] < height * 0.7)
                continue;
            const n = step[monitor.name] ?? 0;
            step[monitor.name] = (n + 1) % 6;
            const w = Math.round(width * 0.56), h = Math.round(height * 0.62);
            const x = Math.round(monitor.x + width * 0.1 + n * 48), y = Math.round(monitor.y + height * 0.1 + n * 40);
            const window = "window = 'address:0x" + t.address + "' })";
            Hyprland.dispatch("hl.dsp.window.resize({ x = " + w + ", y = " + h + ", " + window);
            Hyprland.dispatch("hl.dsp.window.move({ x = " + x + ", y = " + y + ", " + window);
        }
    }

    // Pinned cards stay open beside everything else: name -> its screen.
    property var kept: ({})
    function setKept(name, screen) {
        const next = Object.assign({}, kept);
        if (screen)
            next[name] = screen;
        else
            delete next[name];
        kept = next;
    }
    function shut(name) { setKept(name, null); }
    // The pin. Each step leaves the card open: first the new state, then the old one goes.
    function keep(name, on) {
        Settings.pinnedCards = Settings.pinnedCards.filter(c => c !== name).concat(on ? [name] : []);
        if (on) {
            setKept(name, openScreen);
            open = "";
        } else {
            openScreen = kept[name];
            open = name;
            setKept(name, null);
        }
    }

    function toggle(name, screen) {
        if (kept[name] !== undefined) {
            shut(name);
            return;
        }
        if (open === name) {
            open = "";
            return;
        }
        openScreen = screen ?? focusedScreen();
        if (Settings.pinnedCards.includes(name)) {
            open = "";
            setKept(name, openScreen);
        } else {
            open = name;
        }
    }

    function focusedScreen() {
        const monitor = Hyprland.focusedMonitor;
        return Quickshell.screens.find(s => s.name === monitor?.name) ?? Quickshell.screens[0];
    }

    // For scripts and the image's own test.
    IpcHandler {
        target: "workspaces"
        function own(on: bool): void { Workspaces.choose(on); }
        function answer(): string { return Workspaces.answer; }
        function shown(): string { return Quickshell.screens.map(s => s.name + ": " + Workspaces.idsFor(s).map(id => Workspaces.label(id, s)).join(" ")).join(" | "); }
    }
    IpcHandler {
        target: "gestures"
        function run(action: string): void {
            if (action === "apps")
                root.toggle("launcher", null);
            else if (action === "menu" || action === "calendar")
                root.toggle(action, null);
            else if (action === "play")
                Gestures.play();
            else if (action === "lock")
                root.lock();
            else if (action === "term")
                Quickshell.execDetached(["bash", Quickshell.shellPath("default-terminal.sh")]);
            else if (action === "shot")
                Quickshell.execDetached(["avola-screenshot"]);
        }
        function choose(fingers: int, move: string, action: string): void { Gestures.choose(fingers, move, action); }
        function answer(): string { return Gestures.answer; }
    }
    IpcHandler {
        target: "screens"
        function where(): string { return Screens.monitors.map(m => m.name + " " + m.x + "," + m.y + " " + m.scale).join("; "); }
        function look(): void { Screens.refresh(); }
        // As if dragged there and let go.
        function drag(name: string, x: int, y: int): void {
            const i = Screens.monitors.findIndex(m => m.name === name), places = Screens.monitors.map(m => Screens.area(m));
            if (i < 0)
                return;
            Screens.arrange(Screens.dropped(places, i, x, y));
        }
        function scale(name: string, factor: real): void {
            const m = Screens.monitors.find(m => m.name === name);
            if (m)
                Screens.change(m, Object.assign(Screens.now(m), { scale: factor }));
        }
        function main(name: string): void { Screens.makeMain(Screens.monitors.find(m => m.name === name)); }
        function numbers(): void { Screens.showNumbers(); }
    }
    IpcHandler {
        target: "settings"
        function set(key: string, value: string): void { Settings[key] = JSON.parse(value); }
        function place(applet: string, zone: string): void { Settings.place("main", applet, zone); }
        function halo(value: int): void { Settings.setHalo("bar", value); }
        // One more city for the world clock: a line of cities.js. (Lists cannot be handed over.)
        function city(line: string): void { Settings.worldClocks = Settings.worldClocks.concat([line]); }
        function hides(): int { return root.hides; }     // how often the dock went away
        function theme(name: string): void { Theme.use(name); }
        function themeNow(): string { return Theme.name + " " + Theme.dir + " " + Settings.wallpaper + " " + Theme.accent; }
        function tab(name: string): void { root.settingsTab = name; }
        function hide(zone: string, value: string): void { Settings.edit("main", l => l.zones[zone].hide = value); }
        function window(): void { root.open = ""; root.settingsWindow = !root.settingsWindow; }
        function rest(how: string): void { how === "" ? root.wake("asked") : root.rest(how); }
        function sound(name: string): void { Sounds.play(name); }
        // For the image's test: the picture behind everything.
        function picture(): string { return Pictures.current; }
        function nextPicture(): void { Pictures.next(); }
        // For the image's test: did the screen go to rest?
        function resting(): string { return root.resting; }
        // For the image's test: try a size, then keep it or go back.
        function screen(width: int, height: int): void {
            const m = Screens.monitors[0];
            if (m)
                Screens.change(m, { w: width, h: height, rate: "60.00", scale: 1 });
        }
        function screenAnswer(keep: bool): void { keep ? Screens.keep() : Screens.undo(); }
    }

    IpcHandler {
        target: "dock"
        // The lines of a program's menu; with a label, also a click on that line.
        function menu(id: string, label: string): string { Apps.menuAnswer = ""; Apps.menuAsked(id, label); return Apps.menuAnswer; }
    }
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle("launcher", null); }
        // For the image's test: does the search know this program?
        function start(id: string): void { Apps.open(id); }
        function knows(id: string): bool { return DesktopEntries.byId(id) !== null; }
        function picture(id: string): string { return Icons.picture(DesktopEntries.byId(id)?.icon); }
        // For the image's test: which programs would show no picture?
        function plain(): string {
            return DesktopEntries.applications.values.filter(e => Icons.picture(e.icon) === "").map(e => e.id).join(" ");
        }
    }

    // Looked at from the start, so it knows which player was used last.
    readonly property bool music: Player.current !== null

    // The settings lie above all windows, so they step aside while you choose.
    function choosePicture(folder) {
        const screen = openScreen, panel = open === "settings";
        if (panel)
            open = "";
        Pictures.pick(folder ? "folder" : "file", path => {
            if (path !== "")
                Settings[folder ? "wallpaperFolder" : "wallpaperFile"] = path;
            if (panel && root.open === "")
                root.toggle("settings", screen);
        });
    }

    function lock() {
        open = "";
        lockScreen.locked = true;
    }

    function floatWindow() {
        const screen = focusedScreen();
        Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("float-window.sh"),
            Math.round(screen.width * 0.6), Math.round(screen.height * 0.65)]);
    }

    IpcHandler {
        target: "window"
        function float(): void { root.floatWindow(); }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.lock(); }
        function locked(): bool { return lockScreen.locked; }
    }

    LockScreen { id: lockScreen }
    Binding { target: Pictures; property: "away"; value: lockScreen.locked || root.resting !== "" }
    PasswordPrompt {}

    // New Bluetooth devices.
    LazyLoader { active: Pairing.question !== null || Pairing.shown !== ""; PairingAsk {} }
    IpcHandler {
        target: "pairing"
        function ready(): bool { return Pairing.ready; }
        function asking(): string { return Pairing.question ? Pairing.question.kind + " " + Pairing.question.name + " " + Pairing.question.code : ""; }
        function shown(): string { return Pairing.shown; }
        function answer(yes: bool, text: string): void { Pairing.answer(yes, text); }
        function adapter(): bool { return Bluetooth.defaultAdapter !== null; }
        function pair(address: string): void { Pairing.pair(Bluetooth.devices.values.find(d => d.address === address)); }
        function failed(): string { return Pairing.failed; }
    }
    property bool driverKey: false      // the window for the driver key's password
    property bool installing: false
    LazyLoader { active: root.driverKey; DriverKey { shell: root; installing: root.installing } }
    property string keyAnswer: ""       // "set", "skip" or "back"
    IpcHandler {
        target: "driverkey"
        function install(): void { root.installing = true; root.keyAnswer = ""; root.driverKey = true; }
        function open(): bool { return root.driverKey; }
        function answer(): string { return root.keyAnswer; }
    }
    // The installer stick begins with a question: try or install?
    property bool stickAsking: false
    property string stickAnswer: ""     // "try" or "install"
    property string stickLanguage: ""   // "de_DE", what was chosen there
    property string stickKeyboard: ""   // "de" or "de:nodeadkeys"
    // Counts at once: for this window, and for the keys.
    function stickChoose(language, keyboard) {
        L.chosen = language;
        stickLanguage = language;
        stickKeyboard = keyboard;
        const [layout, variant] = keyboard.split(":");
        // Scripts without a b c get English beside them, for passwords. Alt+Shift switches.
        const two = ["ru", "ua", "by", "bg", "gr", "rs", "mk", "il", "ara", "ir", "th", "ge", "am", "kz", "mn", "in", "bd", "np"].includes(layout) && variant !== "eng";
        System.run(["localectl", "set-x11-keymap", (two ? "us," : "") + layout, "", (two ? "," : "") + (variant ?? ""), two ? "grp:alt_shift_toggle" : ""], "", () => {});
    }
    LazyLoader { active: root.stickAsking; TryInstall { shell: root } }
    IpcHandler {
        target: "stick"
        function ask(): void { root.stickAnswer = ""; root.stickAsking = true; }
        function asking(): bool { return root.stickAsking; }
        function answer(): string { return root.stickAnswer; }
        function chosen(): string { return root.stickLanguage + " " + root.stickKeyboard; }
        function choose(language: string, keyboard: string): void { root.stickChoose(language, keyboard); }
    }

    Notifications {}
    Idle { shell: root }
    // For the image's test; it also starts the watch over the batteries.
    IpcHandler {
        target: "batteries"
        function list(): string { return (Batteries.laptop ? "laptop " + Batteries.percent(Batteries.laptop) + "; " : "") + Batteries.extras.map(d => d.model + " " + Batteries.percent(d)).join("; "); }
        function look(): void { Batteries.look(); }
    }
    Component.onCompleted: { Batteries.look(); KeyLight.level; Pairing.start(); }
    IpcHandler {
        target: "keylight"
        function step(by: int): void { KeyLight.step(by); }
        function level(): int { return KeyLight.level; }
        function find(): void { KeyLight.find(); }      // for the image's test
    }

    // The pop-ups by name, for the shortcuts.
    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.fromLogo = false; root.toggle(name, null); }
        // For the image's test.
        function pin(name: string, on: bool): void { root.keep(name, on); }
        function pinned(name: string): bool { return root.kept[name] !== undefined; }
        function opened(): string { return root.open + (root.open === "settings" ? " " + root.settingsTab + " " + root.systemPart : ""); }
    }

    // For the image's test: the menu, and the page "System" without clicks.
    IpcHandler {
        target: "menu"
        function logo(): void { root.fromLogo = true; root.toggle("menu", null); }
        function type(text: string): void { menuLoader.item?.type(text); }
        function enter(): void { menuLoader.item?.enter(); }
        function where(): string { return menuLoader.item?.where() ?? "closed"; }
        function first(): string { return menuLoader.item?.items[0]?.name ?? ""; }
        function opened(): string { return root.open + " " + root.settingsTab + " " + root.systemPart; }
    }
    IpcHandler {
        target: "system"
        property string answer: "none"
        function part(name: string): void { root.settingsTab = "system"; root.systemPart = name; }
        function zone(name: string): void { answer = "waiting"; System.setZone(name, (ok, why) => answer = ok ? "ok" : why); }
        // The password is made up here, so it is on no command line.
        function newUser(login: string, admin: bool): void {
            answer = "waiting";
            System.newUser(login, login, admin, "starhaven-" + login, (ok, why) => answer = ok ? "ok" : why);
        }
        function removeUser(login: string): void { answer = "waiting"; System.admin(["remove", login, "delete"], "", (ok, why) => answer = ok ? "ok" : why); }
        function said(): string { return answer; }
        function time(): string { return Qt.formatDateTime(new Date(), "HH:mm"); }
        function night(): string { return Night.active + " " + Night.clockText(Night.sun[0]) + " " + Night.clockText(Night.sun[1]); }
    }

    // Keyboard, mouse and touchpad. "de:nodeadkeys" is a layout and its variant.
    function applyInput() {
        const text = s => "'" + s.replace(/[^A-Za-z0-9_.,:-]/g, "") + "'";
        const speed = v => ((v - 50) / 50).toFixed(2);
        // The blue screen for the driver key only knows an American keyboard. So its password is typed on one
        // here too: the same keys work there, whatever is printed on them.
        const layouts = root.driverKey ? ["us"] : Settings.kbLayout === "" && Settings.kbSecond === "" ? Settings.kbSystems
            : [Settings.kbLayout || Settings.kbSystem, Settings.kbSecond].filter(k => k !== "");
        const keys = " kb_layout = " + text(layouts.map(k => k.split(":")[0]).join(","))
            + ", kb_variant = " + text(layouts.map(k => k.split(":")[1] ?? "").join(","))
            + ", kb_options = " + text(layouts.length > 1 ? "grp:alt_shift_toggle" : "") + ",";
        const lua = "hl.config({ input = {" + keys + " repeat_rate = " + Settings.kbRate + ", repeat_delay = " + Settings.kbDelay
            + ", sensitivity = " + speed(Settings.mouseSpeed) + ", natural_scroll = " + Settings.mouseNatural
            + ", touchpad = { natural_scroll = " + Settings.touchNatural + ", tap_to_click = " + Settings.touchTap
            + ", disable_while_typing = " + Settings.touchTyping + " } } })";
        // Touchpads have a speed of their own.
        System.run(["hyprctl", "devices", "-j"], "", (code, out) => {
            const mice = code === 0 ? JSON.parse(out).mice : [];
            const pads = mice.filter(m => /touchpad|trackpad/i.test(m.name))
                .map(m => "\nhl.device({ name = " + text(m.name) + ", sensitivity = " + speed(Settings.touchSpeed) + ", natural_scroll = " + Settings.touchNatural + " })");
            Quickshell.execDetached(["hyprctl", "eval", lua + pads.join("")]);
        });
    }
    Timer { id: newKeyboard; interval: root.stickAsking ? 50 : 1500; onTriggered: input.restart() }
    onDriverKeyChanged: input.restart()
    Timer { id: input; interval: 200; onTriggered: { root.applyInput(); Gestures.apply(); Workspaces.apply(); } }

    // Window settings live in Hyprland; the shell hands them over.
    function applyHyprland() {
        const colour = c => c.toString().slice(1);
        const value = Settings.haloWindow;
        const halo = Settings.windowHalo && value > 0;
        const shadow = Settings.windowHalo && value < 0;
        const line = [0, 1, 2, 4, 6, 8, 10][Settings.border] ?? 2;
        const glow = "rgba(" + colour(Theme.glowColour(value)) + Math.round(Theme.glowAlpha(value) * 255).toString(16).padStart(2, "0") + ")";
        const lua = "hl.config({"
            + " general = { resize_on_border = true, extend_border_grab_area = 22, hover_icon_on_border = true, gaps_in = 4, gaps_out = 6, border_size = " + (halo ? Math.min(line, 1) : line) + ","
            + " col = { active_border = 'rgba(" + colour(Theme.accent) + (halo ? "8c" : "ff") + ")', inactive_border = 'rgb(" + colour(Theme.line) + ")' } },"
            + " decoration = { rounding = " + Math.round(Theme.corner(32)) + ", shadow = { enabled = " + (halo || shadow)
            + ", range = " + Theme.reach + ", render_power = 3,"
            + " color = '" + glow + "', color_inactive = '" + (shadow ? glow : "rgba(00000000)") + "' }"
            // One decoration table only: a second one would wipe out the first.
            + ", active_opacity = " + (1 - Settings.seeActive / 100) + ", inactive_opacity = " + (1 - Settings.seeInactive / 100)
            + ", blur = { enabled = " + Settings.blur + ", size = 6, passes = 2 } },"
            + " misc = { mouse_move_enables_dpms = true, key_press_enables_dpms = true },"
            + " animations = { enabled = " + Settings.animations + " } })"
            // Without tiling a window floats from its first moment. Set free later, one that is
            // alone on its workspace would keep the size of the whole screen.
            // A program's own "-" button: into the dock, like Super+Q. Once per start of Hyprland or reload.
            + "\nif not avola_minimize then avola_minimize = hl.on('window.minimize', function(w, on)"
            + " if w and on ~= false then hl.dispatch(hl.dsp.window.move({ window = w, workspace = 'special:minimized', follow = false })) end end) end"
            + "\nhl.window_rule({ name = 'avola-free', match = { class = '.*' }, float = true, enabled = " + !Settings.tiling + " })";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }
    // Programs take the same colours.
    function applyLook() {
        Quickshell.execDetached(["/usr/bin/python3", "-B", Quickshell.shellPath("apply-look.py"), JSON.stringify({
            folders: Theme.spec.style.folders ?? { shape: "classic", line: 2.6 },
            pointer: Theme.pointerDir, mode: Theme.mode, shape: Settings.pointerShape, busy: Settings.pointerBusy, size: Settings.pointerSize, roundness: Settings.roundness,
            colours: { window: "" + Theme.window, text: "" + Theme.text, field: "" + Theme.field, card: "" + Theme.solidCard,
                line: "" + Theme.line, accent: "" + Theme.accent, onAccent: "" + Theme.accentText }
        })]);
    }
    // Title bars come from a plugin. Loading it, and every reload, clears the buttons,
    // so they are added after each reload, and a new colour asks for a reload.
    readonly property string barPlugin: "/usr/lib64/hyprland/libhyprbars.so"
    function loadTitleBars() {
        Quickshell.execDetached(["hyprctl", "plugin", Settings.titleBars ? "load" : "unload", barPlugin]);
    }
    function addTitleButtons() {
        if (!Settings.titleBars)
            return;
        const lua = c => "rgb(" + c.toString().slice(-6) + ")";
        const button = (icon, action, close) => "hl.plugin.hyprbars.add_button({ size = 18, icon = '" + icon + "', bg_color = '"
            + lua(close ? Theme.accent : Theme.line) + "', fg_color = '" + lua(close ? Theme.accentText : Theme.text) + "', action = [[" + action + "]] })\n";
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ plugin = { hyprbars = { bar_height = 28, bar_color = '" + lua(Theme.solidBar) + "', ['col.text'] = '" + lua(Theme.text)
            + "', bar_text_size = 10, bar_text_font = 'DejaVu Sans', bar_part_of_window = true, bar_precedence_over_border = true, bar_padding = 10, bar_button_padding = 8,"
            + " on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })']] } } })\n"
            // From the right edge inwards.
            + button("\u00d7", "hyprctl dispatch 'hl.dsp.window.close()'", true)
            + button("\u25a1", "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\" })'", false)
            + button("\u2013", "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })'", false)
            + button("\u25c7", "quickshell ipc -p " + Quickshell.shellDir + " call window float", false)]);
    }
    Timer { id: titleButtons; interval: 150; onTriggered: root.addTitleButtons() }
    function recolourTitleBars() {
        if (Settings.titleBars)
            recolour.restart();
    }
    Timer { id: recolour; interval: 500; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    Timer { id: look; interval: 400; onTriggered: root.applyLook() }
    Connections {
        target: Theme
        function onAccentChanged() { apply.restart(); look.restart(); root.recolourTitleBars(); }
        function onWindowChanged() { look.restart(); root.recolourTitleBars(); }
        function onModeChanged() { look.restart(); }
        function onPointerDirChanged() { look.restart(); }
    }

    Timer { id: welcome; interval: 4000; onTriggered: {
        Apps.run("io.github.markuspeter.PTLA", ["ptla", "--startup"]);
        // The live system on the installer stick shows its installer instead.
        live.running = Settings.welcome;
    } }
    property bool welcoming: false      // the tour is open
    Process { id: live; command: ["test", "-e", "/usr/share/avola/live"]; onExited: code => { if (code !== 0) root.welcoming = true; } }
    LazyLoader {
        id: tour
        active: root.welcoming
        Welcome { shell: root }
    }
    IpcHandler {
        target: "welcome"
        function open(): void { root.welcoming = true; }
        // For the image's test.
        function showing(): bool { return root.welcoming; }
        function page(number: int): void { if (tour.item) tour.item.page = number; }
        function close(): void { root.welcoming = false; }
    }
    Timer { id: tile; interval: 250; onTriggered: root.applyTiling() }
    // A dragged slider sends many values: hand over the last one.
    Timer { id: apply; interval: 80; onTriggered: root.applyHyprland() }

    Connections {
        target: Settings
        function onWindowHaloChanged() { apply.restart(); }
        function onHaloWindowChanged() { apply.restart(); }
        function onHaloReachChanged() { apply.restart(); }
        function onBorderChanged() { apply.restart(); }
        function onAnimationsChanged() { apply.restart(); }
        function onRoundnessChanged() { apply.restart(); look.restart(); }
        function onTitleBarsChanged() { if (Settings.ready) root.loadTitleBars(); }
        function onReadyChanged() {
            if (Settings.titleBars)
                root.loadTitleBars();
            // The tour and PTLA-portal, each until its box "Show at startup" is unticked.
            welcome.start();
            apply.restart();
            look.restart();
            input.restart();
            Night.again();
            Sounds.play("desktop-login");
            Screens.restore();
        }
        function onKbLayoutChanged() { input.restart(); }
        // The installer tries several keyboards while it works one out; only the last one counts.
        function onKbSystemsChanged() { newKeyboard.restart(); }
        function onKbSecondChanged() { input.restart(); }
        function onKbRateChanged() { input.restart(); }
        function onKbDelayChanged() { input.restart(); }
        function onMouseSpeedChanged() { input.restart(); }
        function onMouseNaturalChanged() { input.restart(); }
        function onTouchSpeedChanged() { input.restart(); }
        function onTouchNaturalChanged() { input.restart(); }
        function onTouchTapChanged() { input.restart(); }
        function onTouchTypingChanged() { input.restart(); }
        function onGesturesChanged() { Gestures.apply(); }
        function onGesturesOnChanged() { Gestures.apply(); }
        function onPointerShapeChanged() { look.restart(); }
        function onPointerBusyChanged() { look.restart(); }
        function onPointerSizeChanged() { look.restart(); }
        function onSeeActiveChanged() { apply.restart(); }
        function onSeeInactiveChanged() { apply.restart(); }
        function onBlurChanged() { apply.restart(); }
        function onTilingChanged() {
            if (!Settings.ready)
                return;
            // First ask Hyprland how the windows are now.
            Hyprland.refreshToplevels();
            tile.restart();
            apply.restart();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") {
                apply.restart();
                input.restart();
                Night.again();
                titleButtons.restart();
                Screens.restore();
            }
            if (event.name === "monitoraddedv2" || event.name === "monitorremovedv2")
                Screens.restore();
            if (event.name === "openwindow" && !Settings.tiling) {
                // address, workspace, class, title
                const parts = event.data.split(",");
                if (root.ours(parts[2], parts.slice(3).join(","))) {
                    root.setFloat(parts[0], true);
                    root.fresh = root.fresh.concat([parts[0]]);
                    measure.restart();
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens
        Wallpaper {
            required property var modelData
            screen: modelData
        }
    }

    readonly property var barScreens: Quickshell.screens.filter(s => Settings.barsOn(s))

    Variants {
        model: Settings.bottom ? [] : root.barScreens
        Dock {
            required property var modelData
            screen: modelData
            shell: root
        }
    }

    Variants {
        model: root.barScreens
        SidePanels {
            screen: modelData
            shell: root
            rightSide: false
        }
    }

    Variants {
        model: root.barScreens
        SidePanels {
            screen: modelData
            shell: root
            rightSide: true
        }
    }

    Variants {
        model: root.barScreens
        TopBar {
            required property var modelData
            screen: modelData
            shell: root
        }
    }

    // The bottom panel, instead of the dock.
    Variants {
        model: Settings.bottom ? root.barScreens : []
        TopBar {
            required property var modelData
            screen: modelData
            shell: root
            place: "dock"
        }
    }

    LazyLoader {
        active: root.open === "launcher"
        Launcher { shell: root }
    }

    LazyLoader {
        id: menuLoader
        active: root.open === "menu"
        SystemMenu { shell: root }
    }

    LazyLoader {
        active: root.open === "settings"
        SettingsPanel { shell: root }
    }

    LazyLoader {
        active: root.settingsWindow
        SettingsWindow { shell: root }
    }

    LazyLoader {
        active: root.open === "caffeine"
        CaffeinePanel { shell: root }
    }

    Variants {
        model: root.resting !== "" ? Quickshell.screens : []
        Saver {
            required property var modelData
            screen: modelData
            shell: root
        }
    }

    LazyLoader {
        active: root.open === "screens"
        ScreensPanel { shell: root }
    }

    Variants {
        model: Screens.numbers ? Quickshell.screens : []
        ScreenNumber {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Screens.pending ? Quickshell.screens : []
        ScreensAsk {
            required property var modelData
            screen: modelData
        }
    }

    LazyLoader {
        active: root.open === "plug"
        PlugPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "sound"
        SoundPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "network"
        NetworkPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "bluetooth"
        BluetoothPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "battery"
        BatteryPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "calendar" || root.kept.calendar !== undefined
        ClockCard { shell: root }
    }

    LazyLoader {
        active: root.open === "pulse" || root.kept.pulse !== undefined
        PulsePanel { shell: root }
    }

    LazyLoader {
        active: root.open === "clipboard"
        ClipboardPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "power"
        PowerPanel { shell: root }
    }

    LazyLoader {
        active: root.open === "keys"
        KeysPanel { shell: root }
    }
}
