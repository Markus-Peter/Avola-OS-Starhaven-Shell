// The body of a bar with its halo or shadow.
import QtQuick
import Quickshell

Rectangle {
    id: body
    property int strength: 50       // -100 (shadow) to 100 (halo), 0 is flat

    color: Theme.bar
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.55)

    ShaderEffect {
        visible: body.strength !== 0
        anchors.fill: parent
        anchors.margins: -Theme.reach
        property color colour: Theme.glowColour(body.strength)
        property size full: Qt.size(width, height)
        property real range: Theme.reach
        property real radius: body.radius
        property real strength: Theme.glowAlpha(body.strength)
        fragmentShader: Quickshell.shellPath("glow.frag.qsb")
    }
}
