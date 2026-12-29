// How long the screen stays on: right click on the cup.
import QtQuick

Popup {
    id: panel
    cardWidth: 260
    cardHeight: rows.implicitHeight + 28

    function pick(minutes) {
        if (minutes < 0)
            Caffeine.off();
        else
            Caffeine.start(minutes);
        shell.open = "";
    }

    Column {
        id: rows
        width: parent.width
        spacing: 4

        Text { text: "Caffeine"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Line { label: "Off"; on: !Caffeine.on; onClicked: panel.pick(-1) }
        Repeater {
            model: Settings.caffeineTimes
            Line {
                required property int modelData
                label: "For " + Caffeine.lasting(modelData)
                onClicked: panel.pick(modelData)
            }
        }
        Line { label: "No limit"; on: Caffeine.on && Caffeine.until === 0; onClicked: panel.pick(0) }
        Text {
            visible: Caffeine.on && Caffeine.until > 0
            text: "On until " + Qt.formatDateTime(new Date(Caffeine.until * 1000), "HH:mm")
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
    }
}
