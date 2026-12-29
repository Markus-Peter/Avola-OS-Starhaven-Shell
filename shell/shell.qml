// The Avola Starhaven shell. Started by Hyprland: quickshell -p /usr/share/avola/shell
//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

ShellRoot {
    id: root

    // Which panel is open: "", "launcher" or "settings", and on which screen.
    property string open: ""
    property var openScreen: null

    function toggle(name, screen) {
        if (open === name) {
            open = "";
            return;
        }
        openScreen = screen ?? focusedScreen();
        open = name;
    }

    function focusedScreen() {
        const monitor = Hyprland.focusedMonitor;
        return Quickshell.screens.find(s => s.name === monitor?.name) ?? Quickshell.screens[0];
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.toggle("launcher", null); }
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

    Notifications {}
    Idle { shell: root }

    // The pop-ups by name, for the shortcuts.
    IpcHandler {
        target: "panel"
        function toggle(name: string): void { root.toggle(name, null); }
    }

    // Window settings live in Hyprland; the shell hands them over.
    function applyHyprland() {
        const halo = Settings.windowHalo;
        const colour = c => c.toString().slice(1);
        const lua = "hl.config({"
            + " general = { gaps_in = " + (halo ? 8 : 4) + ", gaps_out = " + (halo ? 18 : 8) + ","
            + " border_size = " + (halo ? 0 : 2) + ","
            + " col = { active_border = 'rgb(" + colour(Theme.accent) + ")', inactive_border = 'rgb(" + colour(Theme.line) + ")' } },"
            + " decoration = { rounding = " + Math.round(Theme.corner(32)) + ", shadow = { enabled = " + halo + ", range = 18, render_power = 2,"
            + " color = 'rgba(" + colour(Theme.accent) + "cc)', color_inactive = 'rgba(00000000)' } },"
            + " animations = { enabled = " + Settings.animations + " } })";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    Connections {
        target: Settings
        function onWindowHaloChanged() { root.applyHyprland(); }
        function onAnimationsChanged() { root.applyHyprland(); }
        function onRoundnessChanged() { root.applyHyprland(); }
        function onReadyChanged() { root.applyHyprland(); }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.applyHyprland();
        }
    }

    Variants {
        model: Quickshell.screens
        Wallpaper {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens
        Dock {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens
        TopBar {
            required property var modelData
            screen: modelData
            shell: root
        }
    }

    LazyLoader {
        active: root.open === "launcher"
        Launcher { shell: root }
    }

    LazyLoader {
        active: root.open === "settings"
        SettingsPanel { shell: root }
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
        active: root.open === "calendar"
        CalendarPanel { shell: root }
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
