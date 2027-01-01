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

    // Keys that give something else on an American keyboard, for the keyboard of this computer.
    readonly property string strange: ({
        de: "\u00e4 \u00f6 \u00fc \u00df y z -", at: "\u00e4 \u00f6 \u00fc \u00df y z -", ch: "\u00e4 \u00f6 \u00fc y z -",
        fr: "a q w z m \u00e9 \u00e8 \u00e0 \u00e7 -", it: "\u00e0 \u00e8 \u00e9 \u00ec \u00f2 \u00f9 -", es: "\u00f1 \u00e7 \u00e1 \u00e9 -",
        br: "\u00e7 \u00e1 \u00e3 ; /", ru: "\u0439 \u0446 \u0443 \u043a \u0435 \u043d \u2026", gb: "\" @ # ~"
    })[(Settings.kbLayout || Settings.kbSystems[Settings.kbSystems.length - 1]).split(":")[0]] ?? ""

    function save() {
        if (busy)
            return;
        // Typed on an American keyboard, like later at the blue screen (shell.qml, applyInput).
        if (!/^[!-~]{6,16}$/.test(first.text)) {
            trouble = L.t("6 to 16 characters, without spaces.");
            return;
        }
        if (first.text !== second.text) {
            trouble = L.t("The two passwords are not the same.");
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
    function close(answer) { shell.keyAnswer = answer; shell.driverKey = false; }
    function leave() { close(done ? "set" : "back"); }

    Item {
        id: keys
        focus: true
        Keys.onReturnPressed: if (window.done) window.close("set")
        Keys.onEscapePressed: window.leave()
        anchors.fill: parent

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

                Text { text: window.done ? L.t("All set") : window.installing ? L.t("One small thing first") : L.t("A password for the driver key"); color: Theme.text; font.pixelSize: 17; font.bold: true }
                Text {
                    visible: !window.done
                    width: parent.width
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    text: window.installing
                        ? L.t("Avola brings drivers for TUXEDO laptops, for the keyboard light and the fans. Your computer is well protected (Secure Boot is on), so it asks you once whether you want them.\n\nThink of a short password for that question. You type it once at the next start and never again.")
                        : L.t("Secure Boot is on: this computer only loads drivers it trusts. The TUXEDO drivers (keyboard light, fans) are signed with Avola's own key, which it does not know yet.\n\nChoose a password for this. You need it only once, at the next start.")
                    color: Theme.text
                    font.pixelSize: 13
                    lineHeight: 1.1
                }
                Rectangle {
                    visible: !window.done
                    width: parent.width
                    height: note.implicitHeight + 20
                    radius: Math.min(14, Theme.corner(28))
                    color: Qt.alpha(Theme.warning, 0.1)
                    border.width: 1
                    border.color: Qt.alpha(Theme.warning, 0.6)
                    Text {
                        id: note
                        x: 12
                        y: 10
                        width: parent.width - 24
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        text: L.t("Important: here and on the blue screen you type on an American keyboard, whatever is printed on your keys. Best use only simple letters and numbers.")
                            + (window.strange ? "\n" + L.t("Avoid on your keyboard: %1", window.strange) : "")
                        color: Theme.text
                        font.pixelSize: 13
                        lineHeight: 1.1
                    }
                }
                Field { id: first; visible: !window.done; width: parent.width; secret: true; hint: L.t("6 to 16 characters, without spaces"); onAccepted: second.grab() }
                Field { id: second; visible: !window.done; width: parent.width; secret: true; hint: L.t("The same password again"); onAccepted: window.save() }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    textFormat: Text.StyledText
                    text: "<b>" + (window.installing ? L.t("At the next start after installing a blue screen appears.") : L.t("At the next start a blue screen appears.")) + "</b> "
                        + L.t("Press a key within 10 seconds, then choose:") + "<br><b>Enroll MOK \u2192 Continue \u2192 Yes \u2192 " + L.t("your password") + " \u2192 Reboot</b><br>"
                        + L.t("If you miss it, the computer starts normally, only without these drivers. You can repeat this in the Avola menu: About this computer.")
                    color: Theme.text
                    font.pixelSize: 13
                    lineHeight: 1.1
                }
                Text { visible: window.trouble !== ""; width: parent.width; wrapMode: Text.WordWrap; text: window.trouble; color: Theme.warning; font.pixelSize: 12 }
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    PushButton { visible: !window.done; text: window.installing ? L.t("Back") : L.t("Cancel"); onClicked: window.close("back") }
                    PushButton { visible: !window.done && window.installing; text: L.t("Without these drivers"); onClicked: window.close("skip") }
                    PushButton { visible: !window.done; strong: true; text: window.busy ? L.t("Please wait") : window.installing ? L.t("Continue") : L.t("Set the password"); onClicked: window.save() }
                    PushButton { visible: window.done; strong: true; text: window.installing ? L.t("On to the installer") : L.t("Done"); onClicked: window.close("set") }
                }
            }
        }
    }
    Component.onCompleted: first.grab()
}
