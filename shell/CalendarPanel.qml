// The month under the clock.
import QtQuick

Popup {
    id: panel
    applet: "clock"
    side: "middle"
    cardWidth: 280
    cardHeight: rows.implicitHeight + 28

    property int shift: 0
    readonly property var today: new Date()
    readonly property var month: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    // Weeks start on Monday.
    readonly property int lead: (month.getDay() + 6) % 7
    readonly property int days: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()

    Column {
        id: rows
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 22
            Text {
                text: "\u25c0"; color: Theme.text; font.pixelSize: 13
                anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: panel.shift-- }
            }
            Text {
                anchors.centerIn: parent
                text: panel.month.toLocaleDateString(Qt.locale("de_AT"), "MMMM yyyy")
                color: Theme.text
                font.pixelSize: 13
                font.bold: true
            }
            Text {
                text: "\u25b6"; color: Theme.text; font.pixelSize: 13
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: panel.shift++ }
            }
        }
        Grid {
            columns: 7
            Repeater {
                model: ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
                Text {
                    required property string modelData
                    width: rows.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.accent
                    font.pixelSize: 11
                }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property int day: index - panel.lead + 1
                    readonly property bool now: panel.shift === 0 && day === panel.today.getDate()
                    width: rows.width / 7
                    height: 26
                    radius: Theme.corner(height)
                    color: now ? Theme.accent : "transparent"
                    Text {
                        anchors.centerIn: parent
                        visible: parent.day >= 1 && parent.day <= panel.days
                        text: parent.day
                        color: parent.now ? Theme.accentText : Theme.text
                        font.pixelSize: 12
                    }
                }
            }
        }
    }
}
