// The clock's big card: calendar, world clock, player and reminder.
import QtQuick
import Quickshell

Popup {
    id: panel
    name: "calendar"
    applet: "clock"
    side: ["p1", "p2"].includes(layout.at.clock) ? "left" : ["p3", "p4"].includes(layout.at.clock) ? "right" : "middle"
    cardWidth: Math.min(1180, screen.width - 40)
    cardHeight: Math.min(540, screen.height - 2 * away)

    readonly property real unit: (width_ - 20) / 67
    readonly property real width_: cardWidth - 28

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Item {
        id: left
        width: panel.unit * 19
        height: parent.height
        Text {
            id: time
            text: Qt.formatDateTime(clock.date, Settings.timeFormat)
            color: Theme.text
            font.pixelSize: 46
            font.bold: true
            font.features: ({ "tnum": 1 })
        }
        Text {
            id: day
            anchors.top: time.bottom
            width: parent.width
            text: clock.date.toLocaleDateString(Qt.locale("de_AT"), "dddd, d. MMMM yyyy")
            elide: Text.ElideRight
            color: Theme.text
            opacity: 0.7
            font.pixelSize: 13
        }
        Tile {
            anchors { left: parent.left; right: parent.right; top: day.bottom; topMargin: 10; bottom: parent.bottom }
            ClockCalendar { anchors.fill: parent; today: clock.date }
        }
    }
    Tile {
        id: world
        anchors.left: left.right
        anchors.leftMargin: 10
        width: panel.unit * 32
        height: parent.height
        title: L.t("World clock")
        // Its head sits beside the title.
        WorldClock { anchors.fill: parent; anchors.topMargin: -28; now: clock.date }
    }
    Column {
        anchors.left: world.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        height: parent.height
        spacing: 10
        Tile { width: parent.width; height: 190; title: L.t("Playing"); PlayerTile { anchors.fill: parent } }
        Tile { width: parent.width; height: parent.height - 200; title: L.t("Reminder"); ReminderTile { anchors.fill: parent } }
    }
    PinButton { anchors.right: parent.right; anchors.rightMargin: 6; y: 6; shell: panel.shell; card: panel.name }
}
