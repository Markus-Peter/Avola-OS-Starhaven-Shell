// One card of PULSE: name, values, graph, a last line. "Details" makes it as wide
// as the panel and shows more below the graph.
import QtQuick

Rectangle {
    id: card
    required property string name
    property string title
    property string device: ""
    property var values: []             // the first one is the most important
    property var series: []
    property real limit: 0
    property string note: ""
    default property alias more: extra.data
    readonly property bool open: Settings.pulseDetail === name

    height: rows.implicitHeight + 20
    radius: Theme.corner(24)
    color: Qt.alpha(Theme.text, 0.05)
    border.width: 1
    border.color: Qt.alpha(Theme.text, 0.09)

    Column {
        id: rows
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 6
        Item {
            width: parent.width
            height: heading.height
            Text { id: heading; text: card.title; color: Theme.text; font.pixelSize: 13; font.bold: true }
            Text {
                anchors { left: heading.right; leftMargin: 8; right: parent.right; baseline: heading.baseline }
                text: card.device
                elide: Text.ElideRight
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 11
            }
        }
        Flow {
            width: parent.width
            spacing: 4
            Repeater {
                model: card.values.length
                Rectangle {
                    required property int index
                    width: value.implicitWidth + 14
                    height: 20
                    radius: Theme.corner(height)
                    color: index === 0 ? Qt.alpha(Theme.accent, 0.25) : Qt.alpha(Theme.text, 0.09)
                    Text {
                        id: value
                        anchors.centerIn: parent
                        text: card.values[parent.index] ?? ""
                        color: Theme.text
                        font.pixelSize: 11
                        font.features: ({ "tnum": 1 })
                    }
                }
            }
        }
        PulseGraph { visible: card.series.length > 0; width: parent.width; height: card.open ? 130 : 96; series: card.series; limit: card.limit }
        Rectangle { width: parent.width; height: 1; color: Qt.alpha(Theme.text, 0.1) }
        Item {
            width: parent.width
            height: 16
            Text {
                anchors { left: parent.left; right: link.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: card.note
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                opacity: 0.75
                font.pixelSize: 11
            }
            Text {
                id: link
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: card.open ? L.t("Less \u2039") : L.t("Details \u203a")
                color: Theme.accent
                opacity: area.containsMouse ? 1 : 0.8
                font.pixelSize: 11
                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    onClicked: Settings.pulseDetail = card.open ? "" : card.name
                }
            }
        }
        Column { id: extra; visible: card.open; width: parent.width; spacing: 8 }
    }
}
