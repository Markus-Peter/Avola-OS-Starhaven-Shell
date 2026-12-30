// Night light: when it is on, and how warm. Drawn by Hyprland's screen filter.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: night

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int now: clock.hours * 60 + clock.minutes
    readonly property var sun: times(clock.date, Settings.city[1], Settings.city[2])
    readonly property int from: Settings.night === "sun" ? sun[1] : Settings.nightFrom
    readonly property int to: Settings.night === "sun" ? sun[0] : Settings.nightTo
    readonly property bool active: Settings.night === "always"
        || (Settings.night !== "off" && (from <= to ? now >= from && now < to : now >= from || now < to))

    function clockText(minutes) {
        return Qt.formatDateTime(new Date(2000, 0, 1, Math.floor(minutes / 60) % 24, minutes % 60), Settings.timeFormat);
    }

    // Sunrise and sunset in minutes of the local day (NOAA's formula).
    function times(date, latitude, longitude) {
        const rad = Math.PI / 180;
        const day = Math.floor((date - new Date(date.getFullYear(), 0, 0)) / 86400000);
        const g = 2 * Math.PI / 365 * (day - 1);
        const equation = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g)
            - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
        const tilt = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g)
            + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
        const high = Math.cos(90.833 * rad) / (Math.cos(latitude * rad) * Math.cos(tilt)) - Math.tan(latitude * rad) * Math.tan(tilt);
        // No sunset in the far north in summer, no sunrise in winter.
        if (high <= -1)
            return [0, 1440];
        if (high >= 1)
            return [720, 720];
        const half = Math.acos(high) / rad;
        const local = minutes => (Math.round(minutes - date.getTimezoneOffset()) + 2880) % 1440;
        return [local(720 - 4 * (longitude + half) - equation), local(720 - 4 * (longitude - half) - equation)];
    }

    function apply() {
        const set = path => "hl.config({ decoration = { screen_shader = '" + path + "' } })";
        if (!active) {
            Quickshell.execDetached(["hyprctl", "eval", set("")]);
            return;
        }
        const warm = Settings.nightWarmth / 100;
        const file = Quickshell.env("XDG_RUNTIME_DIR") + "/avola-night-" + Settings.nightWarmth + ".frag";
        const filter = "#version 300 es\nprecision highp float;\nin vec2 v_texcoord;\nlayout(location = 0) out vec4 fragColor;\nuniform sampler2D tex;\n"
            + "void main() {\n    vec4 c = texture(tex, v_texcoord);\n    fragColor = vec4(c.r, c.g * " + (1 - 0.4 * warm).toFixed(3)
            + ", c.b * " + (1 - 0.8 * warm).toFixed(3) + ", c.a);\n}\n";
        Quickshell.execDetached(["/usr/bin/bash", "-c", 'printf "%s" "$2" > "$1" && exec hyprctl eval "$3"', "night", file, filter, set(file)]);
    }
    onActiveChanged: later.restart()
    Timer { id: later; interval: 200; onTriggered: night.apply() }
    Connections {
        target: Settings
        function onNightWarmthChanged() { if (night.active) later.restart(); }
        function onReadyChanged() { later.restart(); }
    }
    function again() { if (active) later.restart(); }
}
