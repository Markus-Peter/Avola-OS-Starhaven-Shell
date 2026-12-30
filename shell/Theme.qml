// The colours: Supernova's backgrounds x accents, read from the theme folder.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    readonly property string dir: Quickshell.env("AVOLA_THEME") || "/usr/share/avola/themes/supernova"

    FileView {
        id: file
        path: theme.dir + "/theme.json"
        blockLoading: true
    }
    readonly property var lists: JSON.parse(file.text()).colours
    readonly property var surfaces: lists.surfaces
    readonly property var accents: lists.accents

    readonly property bool light: Settings.mode === "light"
    readonly property string mode: light ? "light" : "dark"
    readonly property var surface: surfaces.find(s => s.id === Settings.surface) ?? surfaces[0]
    readonly property var chosen: accents.find(a => a.id === Settings.accent) ?? accents[0]
    readonly property var base: surface[mode]

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }
    function lum(c) {
        const ch = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }
    function contrast(a, b) {
        const x = lum(a), y = lum(b);
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
    }
    // Lighter on a dark ground, darker on a light one, until it can be read.
    function fit(c, ground, minimum) {
        const toward = lum(ground) > 0.35 ? Qt.color("#000000") : Qt.color("#ffffff");
        for (let i = 0; i < 40 && contrast(c, ground) < minimum; i++)
            c = mix(c, toward, 0.06);
        return c;
    }

    // The same rules as the KDE colour maker.
    readonly property color window: base.s
    readonly property color text: base.t
    readonly property color line: base.l
    readonly property color desktop: base.desktop ?? (light ? mix(window, line, 0.6) : mix(window, Qt.color("#000000"), 0.38))
    readonly property color field: base.field ?? (light ? mix(window, line, 0.25) : mix(window, Qt.color("#000000"), 0.2))
    readonly property color solidBar: base.bar ?? (light ? window : mix(window, Qt.color("#ffffff"), 0.05))
    readonly property color solidCard: base.card ?? (light ? window : mix(window, Qt.color("#ffffff"), 0.07))
    readonly property real seeThrough: Settings.transparency / 100
    readonly property color bar: Qt.alpha(solidBar, 1 - 0.6 * seeThrough)
    readonly property color card: Qt.alpha(solidCard, 1 - 0.35 * seeThrough)
    readonly property color box: mix(solidCard, text, light ? 0.06 : 0.045)
    readonly property color picked: chosen[mode]
    readonly property color accent: fit(light && lum(picked) > 0.9 ? Qt.color("#1a1a1c") : picked, window, 3)
    readonly property color accentText: contrast(Qt.color("#000000"), accent) > contrast(Qt.color("#ffffff"), accent)
        ? "#0a0a0a" : "#ffffff"
    readonly property color warning: fit(Qt.color(lists.status[mode].w), window, 3)

    // Colours that go with the accent, in KDE's order: turns of the colour wheel.
    readonly property var partners: [
        ["Opposite", 180], ["Near opposite", 210], ["Other near opposite", 150],
        ["Neighbour", -25], ["Far neighbour", -45]
    ]
    readonly property var partner: partners[Math.max(0, Math.min(partners.length - 1, Settings.partner))]
    readonly property color partnerColor: fit(Qt.hsla((accent.hslHue + partner[1] / 360 + 1) % 1,
        accent.hslSaturation, light ? Math.min(accent.hslLightness, 0.45) : Math.max(accent.hslLightness, 0.6), 1), window, 3)
    // The colour of the text in the bar.
    readonly property color barText: Settings.barText === "partner" ? partnerColor : text

    // KDE's rule: half the shorter side x Roundness / 100.
    function corner(side) {
        return side / 2 * Settings.roundness / 100;
    }

    readonly property int sideGap: 8
    readonly property int floatGap: 6
    // Halo and shadow, the same for bars and windows. Reach: up to 7.5 mm, 6 pixels each.
    readonly property int reach: Math.max(1, Math.round(Settings.haloReach / 100 * 45))
    function glowRoom(strength) { return strength === 0 ? 0 : reach; }
    function glowColour(strength) { return strength < 0 ? Qt.color("#000000") : accent; }
    // KDE's rule for the edge: 35 to 100 % for a halo, 15 to 70 % for a shadow.
    function glowAlpha(strength) {
        return strength > 0 ? 0.35 + 0.65 * strength / 100 : strength < 0 ? 0.15 - 0.55 * strength / 100 : 0;
    }
    // Room in pop-ups and settings.
    readonly property int glow: 16
}
