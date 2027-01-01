// The themes in the settings: a card for each, and what can be loaded.
import QtQuick

Column {
    id: part
    signal say(string text)
    width: parent.width
    spacing: 8
    Component.onCompleted: Themes.refresh()

    Text { text: L.t("Theme"); color: Theme.text; font.pixelSize: 13; font.bold: true }
    Flow {
        width: parent.width
        spacing: 10
        Repeater {
            model: Themes.list
            Rectangle {
                id: card
                required property var modelData
                readonly property bool used: Theme.themeId === modelData.id
                width: (part.width - 20) / 3
                height: 118 + info.height
                radius: Math.min(14, Theme.corner(28))
                color: Theme.box
                border.width: used ? 2 : 1
                border.color: used ? Theme.accent : Theme.line

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: part.say(L.t(card.modelData.description))
                    onClicked: {
                        if (!card.modelData.here)
                            return;
                        Theme.use(card.modelData.id);
                        part.say(card.modelData.name);
                    }
                }
                Image {
                    x: 8
                    y: 8
                    width: parent.width - 16
                    height: 100
                    source: card.modelData.preview !== "" ? "file://" + card.modelData.preview : ""
                    sourceSize: Qt.size(480, 270)
                    fillMode: Image.PreserveAspectCrop
                    clip: true
                    opacity: card.modelData.here ? 1 : 0.45
                }
                Column {
                    id: info
                    x: 10
                    y: 112
                    width: parent.width - 20
                    spacing: 6
                    bottomPadding: 10
                    Text { textFormat: Text.PlainText; text: card.modelData.name + "  " + card.modelData.version; color: Theme.text; font.pixelSize: 12; font.bold: true }
                    Row {
                        spacing: 6
                        PushButton {
                            visible: !card.modelData.here || card.modelData.newer !== ""
                            strong: true
                            text: Themes.busy === card.modelData.id ? L.t("Loading\u2026") : (card.modelData.here ? L.t("Update") : L.t("Load")) + "  "
                                + Math.round((card.modelData.bytes ?? 0) / 1000000) + " MB"
                            onClicked: Themes.install(card.modelData.id)
                        }
                        PushButton {
                            visible: card.modelData.loaded
                            text: card.modelData.shipped ? L.t("Back to the system's") : L.t("Remove")
                            onClicked: Themes.remove(card.modelData.id)
                        }
                    }
                }
            }
        }
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: Themes.trouble !== "" ? Themes.trouble
            : Themes.list.some(t => !t.here) ? L.t("Loading needs the internet once. A loaded theme can be removed again.") : L.t("New themes appear here with system updates.")
        visible: text !== ""
        color: Themes.trouble !== "" ? Theme.warning : Theme.text
        opacity: Themes.trouble !== "" ? 1 : 0.6
        font.pixelSize: 11
    }
}
