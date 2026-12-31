// The light under the keys. The chosen level is kept: it is set again after the login and after
// sleep, because TUXEDO's own service may set another one there. In between the slider follows the Fn keys.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property string name: ""            // "white:kbd_backlight", empty: this keyboard has no light
    property int most: 0
    property int level: -1
    readonly property bool here: most > 0

    // Through the login service: no password, but only for the person at the screen.
    function send(value) {
        Quickshell.execDetached(["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1/session/auto",
            "org.freedesktop.login1.Session", "SetBrightness", "ssu", "leds", name, String(value)]);
    }
    function set(value) {
        if (!here)
            return;
        level = Math.max(0, Math.min(most, value));
        Settings.keyLight = level;
        moved.restart();
        send(level);
    }
    // For keyboards that leave the light keys to the desktop.
    function step(by) { set(level + by); }

    function look() {
        now.reload();
        const value = parseInt(now.text());
        if (isNaN(value))
            return;
        if (settling.running) {
            if (Settings.keyLight >= 0 && value !== Settings.keyLight)
                send(Math.min(most, Settings.keyLight));
            level = Settings.keyLight >= 0 ? Math.min(most, Settings.keyLight) : value;
        } else if (!moved.running && value !== level) {
            level = value;
            Settings.keyLight = value;
        }
    }

    FileView { id: now; path: root.here ? "/sys/class/leds/" + root.name + "/brightness" : ""; blockLoading: true; blockAllReads: true; printErrors: false }
    Timer { id: settling; interval: 20000 }
    Timer { id: moved; interval: 1500 }
    Timer {
        property double before: 0
        running: root.here && Settings.ready
        repeat: true
        interval: 2000
        onTriggered: {
            const t = Date.now();
            // A gap: the computer has slept.
            if (before === 0 || t - before > 15000)
                settling.restart();
            before = t;
            root.look();
        }
    }
    function find() {
        System.run(["/usr/bin/bash", "-c", 'for l in /sys/class/leds/*kbd_backlight; do [ -e "$l/max_brightness" ] && { echo "${l##*/}"; cat "$l/max_brightness" "$l/brightness"; break; }; done; true'], "", (code, text) => {
            const [led, max, value] = text.split("\n");
            if (!led)
                return;
            name = led;
            level = Number(value);
            most = Number(max);
        });
    }
    Component.onCompleted: find()
}
