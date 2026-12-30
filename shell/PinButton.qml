// Keeps a card open while you work in other windows. The choice is remembered.
import QtQuick

RoundButton {
    required property var shell
    required property string card
    icon: "pin"
    on: shell.kept[card] !== undefined
    colour: Theme.partnerColor
    onClicked: shell.keep(card, !on)
}
