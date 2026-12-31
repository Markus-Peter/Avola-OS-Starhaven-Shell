// Secure Boot only loads drivers whose key the computer knows. This window sets a password for
// Avola's key; the blue screen at the next start asks for it. Shown before installing, and from
// "About this computer".
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell
    property bool installing: false     // on the installer stick
    property bool busy: false
    property bool done: false
    property string trouble: ""

    WlrLayershell.namespace: "avola-password"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.55)

    function save() {
        if (busy)
            return;
        // The blue screen knows only an American keyboard; these keys are the same on a German one.
        if (!/^[a-xA-X0-9]{6,16}$/.test(first.text)) {
            trouble = "6 to 16 characters: only the letters a to x and numbers.";
            return;
        }
        if (first.text !== second.text) {
            trouble = "The two passwords are not the same.";
            return;
        }
        busy = true;
        trouble = "";
        System.admin(["driver-key"], first.text + "\n", (ok, why) => {
            busy = false;
            done = ok;
            trouble = why;
            first.text = second.text = "";
            if (ok)
                keys.forceActiveFocus();
        });
    }
    function close() { shell.driverKey = false; }

    Item {
        id: keys
        focus: true
        Keys.onReturnPressed: if (window.done) window.close()
        Keys.onEscapePressed: window.close()
    }
    Rectangle {
        anchors.centerIn: parent
        width: 520
        height: rows.implicitHeight + 40
        radius: Theme.corner(32)
        color: Theme.solidCard
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.7)

        Column {
            id: rows
            x: 20
            y: 20
            width: parent.width - 40
            spacing: 12

            Text { text: window.done ? "The key password is set" : "A password for the driver key"; color: Theme.text; font.pixelSize: 17; font.bold: true }
            Text {
                visible: !window.done
                width: parent.width
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                text: "Secure Boot is on: this computer only loads drivers it trusts. The TUXEDO drivers (keyboard light, fans) are signed with Avola's own key, which it does not know yet.\n\nChoose a password for this. You need it only once, at the next start."
                color: Theme.text
                font.pixelSize: 13
                lineHeight: 1.1
            }
            Field { id: first; visible: !window.done; width: parent.width; secret: true; hint: "6 to 16 characters: letters a to x and numbers"; onAccepted: second.grab() }
            Field { id: second; visible: !window.done; width: parent.width; secret: true; hint: "The same password again"; onAccepted: window.save() }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                text: "<b>At the next start" + (window.installing ? " after installing" : "") + " a blue screen appears.</b> Press a key within 10 seconds, then choose:<br>"
                    + "<b>Enroll MOK \u2192 Continue \u2192 Yes \u2192 your password \u2192 Reboot</b><br>If you miss it, the computer starts normally"
                    + ", only without these drivers. You can repeat this in the Avola menu: About this computer."
                color: Theme.text
                font.pixelSize: 13
                lineHeight: 1.1
            }
            Text { visible: window.trouble !== ""; width: parent.width; wrapMode: Text.WordWrap; text: window.trouble; color: Theme.warning; font.pixelSize: 12 }
            Row {
                anchors.right: parent.right
                spacing: 8
                PushButton { visible: !window.done; text: window.installing ? "Skip" : "Cancel"; onClicked: window.close() }
                PushButton { visible: !window.done; strong: true; text: window.busy ? "Please wait" : "Set the password"; onClicked: window.save() }
                PushButton { visible: window.done; strong: true; text: window.installing ? "On to the installer" : "Done"; onClicked: window.close() }
            }
        }
    }
    Component.onCompleted: first.grab()
}
