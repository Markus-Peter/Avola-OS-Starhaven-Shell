import QtQuick

Rectangle {
    id: button
    property string icon
    property bool usable: true
    property bool armed: false
    property color colour: Theme.accent
    signal clicked
    signal rightClicked

    implicitWidth: 28
    implicitHeight: 26
    radius: Theme.corner(height)
    color: armed ? Theme.warning : (usable && mouse.containsMouse ? Theme.line : "transparent")
    opacity: usable ? 1 : 0.35

    Icon {
        anchors.centerIn: parent
        width: Math.min(26, Math.round(32 * Settings.buttonSize / 100))
        height: width
        name: button.icon
        colour: button.armed ? Theme.accentText : button.colour
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.usable
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? button.rightClicked() : button.clicked()
    }
}
