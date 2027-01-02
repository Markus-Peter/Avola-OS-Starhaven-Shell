// "Connect ...?" when a Bluetooth device wants to pair, with the code if there is one.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    readonly property var q: Pairing.question
    readonly property bool typing: q?.kind === "pin" || q?.kind === "passkey"

    WlrLayershell.namespace: "avola-password"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: q ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.55)

    function yes() {
        if (!typing)
            Pairing.answer(true);
        else if (code.text.trim() !== "")
            Pairing.answer(true, code.text.trim());
    }
    onTypingChanged: if (typing) code.grab()

    Item {
        focus: true
        Keys.onReturnPressed: window.yes()
        Keys.onEscapePressed: Pairing.answer(false)
    }
    Rectangle {
        anchors.centerIn: parent
        width: 380
        height: rows.implicitHeight + 36
        radius: Theme.corner(32)
        color: Theme.solidCard
        border.width: 1
        border.color: Theme.accent

        Column {
            id: rows
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 12

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: window.q ? L.t("Connect %1?", window.q.name) : L.t("Type this code on %1", Pairing.shownName)
                color: Theme.text
                font.pixelSize: 16
                font.bold: true
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: !window.q ? L.t("Then press Enter on the new keyboard.")
                    : window.q.kind === "compare" ? L.t("Does the device show the same number?")
                    : window.typing ? L.t("Type the code of the device. It is in its manual, often 0000 or 1234.")
                    : L.t("This device wants to pair with your computer.")
                color: Theme.text
                opacity: 0.7
                font.pixelSize: 12
            }
            Text {
                visible: text !== ""
                text: window.q ? (window.q.code ?? "") : Pairing.shown
                color: Theme.accent
                font.pixelSize: 28
                font.bold: true
                font.letterSpacing: 4
            }
            Field { id: code; visible: window.typing; width: parent.width; height: 34; hint: L.t("Code"); onAccepted: window.yes() }
            Row {
                spacing: 8
                PushButton { visible: window.q !== null; strong: true; text: L.t("Connect"); onClicked: window.yes() }
                PushButton {
                    text: window.q ? L.t("Not now") : L.t("Close")
                    onClicked: window.q ? Pairing.answer(false) : Pairing.shown = ""
                }
            }
        }
    }
}
