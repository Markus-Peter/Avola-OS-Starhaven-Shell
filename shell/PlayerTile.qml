// What is playing, with its buttons.
import QtQuick

Item {
    id: tile
    readonly property var player: Player.current

    Text {
        visible: !tile.player
        text: L.t("Nothing playing")
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 12
    }
    Item {
        visible: !!tile.player
        width: parent.width
        height: 76
        Rectangle {
            id: cover
            width: 76
            height: 76
            radius: Theme.corner(20)
            color: Theme.field
            clip: true
            Icon { anchors.centerIn: parent; visible: art.status !== Image.Ready; width: 40; height: 40; name: "record" }
            Image {
                id: art
                anchors.fill: parent
                source: tile.player?.trackArtUrl ?? ""
                sourceSize: Qt.size(160, 160)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Column {
            anchors { left: cover.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 3
            Text {
                width: parent.width
                text: tile.player?.trackTitle || tile.player?.identity || ""
                textFormat: Text.PlainText
                color: Theme.text
                font.pixelSize: 13
                font.bold: true
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: text !== ""
                text: tile.player?.trackArtist ?? ""
                textFormat: Text.PlainText
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }
    Row {
        visible: !!tile.player
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: 18
        RoundButton { width: 34; height: 34; icon: "player-back"; usable: tile.player?.canGoPrevious ?? false; onClicked: tile.player.previous() }
        RoundButton {
            width: 34
            height: 34
            icon: tile.player?.isPlaying ? "pause" : "play"
            usable: tile.player?.canTogglePlaying ?? false
            onClicked: tile.player.togglePlaying()
        }
        RoundButton { width: 34; height: 34; icon: "player-next"; usable: tile.player?.canGoNext ?? false; onClicked: tile.player.next() }
    }
}
