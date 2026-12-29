// The body of a bar with its halo.
import QtQuick
import QtQuick.Effects

Rectangle {
    property int strength: 50       // 0 to 100

    color: Theme.bar
    border.width: 1
    border.color: Qt.alpha(Theme.accent, 0.55)
    layer.enabled: strength > 0
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theme.accent
        shadowBlur: 1
        blurMax: Math.max(2, Math.round(24 * strength / 50))
        shadowOpacity: Math.min(1, 0.85 * strength / 50)
    }
}
