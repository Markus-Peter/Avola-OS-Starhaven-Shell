// Supernova, Red on Black.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property color desktop: "#030304"
    readonly property color bar: "#111113"
    readonly property color card: "#141416"
    readonly property color field: "#060607"
    readonly property color line: "#26262a"
    readonly property color text: "#e9e9ec"
    readonly property color accent: "#e5383b"
    readonly property color accentText: "#0a0a0a"
    readonly property color warning: "#f6c453"

    readonly property int barHeight: 32
    readonly property int sideGap: 16
    readonly property int floatGap: 8
    // Room around a bar for its glow.
    readonly property int glow: 16
}
