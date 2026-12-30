// Time and date. A click shows the month.
import QtQuick
import Quickshell

Item {
    id: face
    required property var shell
    required property var barScreen
    property bool vertical: false
    readonly property bool oneLine: !vertical && Settings.clockLines === 1

    implicitWidth: vertical ? 30 : grid.implicitWidth + 8
    implicitHeight: vertical ? grid.implicitHeight + 6 : 30

    SystemClock { id: clock; precision: SystemClock.Minutes }
    TapHandler { onTapped: face.shell.toggle("calendar", face.barScreen) }

    Grid {
        id: grid
        anchors.centerIn: parent
        columns: face.oneLine ? 2 : 1
        columnSpacing: 8
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        Text {
            text: Qt.formatDateTime(clock.date, face.vertical ? (Settings.hour12 ? "h\nmm\nAP" : "HH\nmm") : Settings.timeFormat)
            horizontalAlignment: Text.AlignHCenter
            color: Theme.barText
            font.pixelSize: 13
            font.bold: true
            font.features: ({ "tnum": 1 })
        }
        Text {
            text: clock.date.toLocaleDateString(Qt.locale("de_AT"), face.vertical ? "d.M." : "ddd d. MMM")
            color: Theme.barText
            opacity: 0.85
            font.pixelSize: face.oneLine ? 12 : 10
        }
    }
}
