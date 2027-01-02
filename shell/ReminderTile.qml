// "In 25 minutes, remind me to ..."
import QtQuick

Item {
    id: tile
    function minutes() { return Math.max(1, Math.min(600, parseInt(amount.text) || 25)); }
    // In steps of five, below five one by one.
    function change(by) {
        const m = minutes();
        amount.text = Math.max(1, Math.min(600, m + by * (by < 0 ? (m > 5 ? 5 : 1) : (m >= 5 ? 5 : 1))));
    }
    function start() {
        amount.text = minutes();
        Reminders.add(minutes(), words.text);
        words.text = "";
    }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 30000; onTriggered: Reminders.load() }

    Row {
        id: when
        spacing: 8
        Text { anchors.verticalCenter: parent.verticalCenter; text: L.t("In"); color: Theme.text; font.pixelSize: 12 }
        RoundButton { icon: "minus"; onClicked: tile.change(-1) }
        Field {
            id: amount
            width: 52
            height: 26
            text: "25"
            onAccepted: tile.start()
        }
        RoundButton { icon: "plus"; onClicked: tile.change(1) }
        Text { anchors.verticalCenter: parent.verticalCenter; text: L.t("min"); color: Theme.text; font.pixelSize: 12 }
    }
    Field {
        id: words
        anchors { top: when.bottom; topMargin: 10; left: parent.left; right: go.left; rightMargin: 8 }
        hint: L.t("Remind me to\u2026")
        onAccepted: tile.start()
    }
    PushButton { id: go; anchors.right: parent.right; anchors.top: words.top; text: L.t("Start"); onClicked: tile.start() }

    ListView {
        anchors { top: words.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
        clip: true
        spacing: 4
        model: Reminders.waiting
        delegate: Item {
            id: entry
            required property var modelData
            width: ListView.view.width
            height: 30
            Text {
                anchors { left: parent.left; right: left_.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: entry.modelData[1] + "  " + (entry.modelData[3] ?? "")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font.pixelSize: 12
            }
            Text {
                id: left_
                anchors { right: gone.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: L.t("in %1 min", entry.modelData[2])
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 11
            }
            RoundButton {
                id: gone
                width: 22
                height: 22
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                icon: "cross"
                colour: Theme.warning
                onClicked: Reminders.cancel(entry.modelData[0])
            }
        }
    }
}
