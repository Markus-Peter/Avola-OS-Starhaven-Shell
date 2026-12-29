// The box of an applet: a tinted background around its parts.
import QtQuick

Rectangle {
    id: applet
    default property alias content: grid.data
    property bool vertical: false
    property alias spacing: grid.spacing

    implicitWidth: vertical ? 30 : grid.implicitWidth + 8
    implicitHeight: vertical ? grid.implicitHeight + 8 : 28
    radius: Theme.corner(28)
    color: Theme.field

    Grid {
        id: grid
        anchors.centerIn: parent
        columns: applet.vertical ? 1 : 20
        spacing: 2
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
    }
}
