// The first window on the installer stick: look around, or install.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell
    property int chosen: 0      // 0 try, 1 install

    WlrLayershell.namespace: "avola-password"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.45)

    function answer(what) { shell.stickAnswer = what; shell.stickAsking = false; }

    component Choice: Rectangle {
        id: choice
        required property int number
        property string title
        property string words
        width: (rows.width - 12) / 2
        height: 118
        radius: Theme.corner(28)
        color: window.chosen === number ? Qt.alpha(Theme.accent, 0.16) : Theme.box
        border.width: window.chosen === number ? 2 : 1
        border.color: window.chosen === number ? Theme.accent : Theme.line
        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 }
            spacing: 6
            Text { text: choice.title; color: Theme.text; font.pixelSize: 17; font.bold: true }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: choice.words; color: Theme.text; opacity: 0.8; font.pixelSize: 13 }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: window.chosen = choice.number
            onClicked: window.answer(choice.number === 1 ? "install" : "try")
        }
    }

    Item {
        focus: true
        Keys.onLeftPressed: window.chosen = 0
        Keys.onRightPressed: window.chosen = 1
        Keys.onTabPressed: window.chosen = 1 - window.chosen
        Keys.onReturnPressed: window.answer(window.chosen === 1 ? "install" : "try")
        Keys.onEnterPressed: window.answer(window.chosen === 1 ? "install" : "try")
        Keys.onEscapePressed: window.answer("try")
    }
    Rectangle {
        anchors.centerIn: parent
        width: 600
        height: rows.implicitHeight + 52
        radius: Theme.corner(36)
        color: Theme.solidCard
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.7)

        Column {
            id: rows
            x: 26
            y: 26
            width: parent.width - 52
            spacing: 16

            Text { text: L.t("Welcome to Avola"); color: Theme.text; font.pixelSize: 22; font.bold: true }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: L.t("This is the full system, running from your USB stick. Have a look around first, or install it right away.")
                color: Theme.text
                font.pixelSize: 14
                lineHeight: 1.1
            }
            Row {
                spacing: 12
                Choice { number: 0; title: L.t("Try Avola"); words: L.t("Look around. Nothing on this computer changes.") }
                Choice { number: 1; title: L.t("Install Avola"); words: L.t("Step by step. You confirm before anything is written.") }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: L.t("You can install at any time: click \"Install Avola\" in the dock.")
                color: Theme.text
                opacity: 0.7
                font.pixelSize: 12
            }
        }
    }
}
