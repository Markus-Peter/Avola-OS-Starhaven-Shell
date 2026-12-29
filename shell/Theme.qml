// Supernova, Red on Black.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: theme

    readonly property color desktop: "#030304"
    readonly property color bar: "#111113"
    readonly property color card: "#141416"
    readonly property color field: "#060607"
    readonly property color box: "#1c1c1f"
    readonly property color line: "#26262a"
    readonly property color text: "#e9e9ec"
    readonly property color accent: "#e5383b"
    readonly property color accentText: "#0a0a0a"
    readonly property color warning: "#f6c453"

    // Colours that go with the accent, in KDE's order: turns of the colour wheel.
    readonly property var partners: [
        ["Opposite", 180], ["Near opposite", 210], ["Other near opposite", 150],
        ["Neighbour", -25], ["Far neighbour", -45]
    ]
    readonly property var partner: partners[Math.max(0, Math.min(partners.length - 1, Settings.partner))]
    readonly property color partnerColor: Qt.hsla((accent.hslHue + partner[1] / 360 + 1) % 1,
        accent.hslSaturation, Math.max(accent.hslLightness, 0.6), 1)
    // The colour of the text in the bar.
    readonly property color barText: Settings.barText === "partner" ? partnerColor : text

    // KDE's rule: half the shorter side x Roundness / 100.
    function corner(side) {
        return side / 2 * Settings.roundness / 100;
    }

    readonly property int barHeight: 32
    readonly property int sideGap: 16
    readonly property int floatGap: 8
    // Room around a bar for its glow.
    readonly property int glow: 16
}
