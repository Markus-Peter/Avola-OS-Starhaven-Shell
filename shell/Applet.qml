// The box of an applet: a tinted background around its parts.
import QtQuick

Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 28
    radius: Theme.corner(height)
    color: Theme.field

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2
    }
}
