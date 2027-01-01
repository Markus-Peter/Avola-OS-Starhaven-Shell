// For how long the screen stays on: right click on the cup. A left click is on or off, without a limit.
import QtQuick

Popup {
    id: panel
    cardWidth: 260
    cardHeight: rows.implicitHeight + 28

    function pick(minutes) {
        Caffeine.start(minutes);
        shell.open = "";
    }

    Column {
        id: rows
        width: parent.width
        spacing: 4

        Text { text: L.t("Caffeine"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Repeater {
            model: Settings.caffeineTimes
            Line {
                required property int modelData
                label: L.t("For %1", Caffeine.lasting(modelData))
                onClicked: panel.pick(modelData)
            }
        }
        Text {
            visible: Caffeine.on && Caffeine.until > 0
            text: L.t("On until %1", Qt.formatDateTime(new Date(Caffeine.until * 1000), Settings.timeFormat))
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
    }
}
