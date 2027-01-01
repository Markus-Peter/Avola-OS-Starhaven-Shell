// The password window: a program asks for administrator rights (polkit).
import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland

Scope {
    id: root

    PolkitAgent { id: agent }

    LazyLoader {
        active: agent.isActive

        PanelWindow {
            id: window
            readonly property var flow: agent.flow
            WlrLayershell.namespace: "avola-password"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            exclusionMode: ExclusionMode.Ignore
            anchors { top: true; bottom: true; left: true; right: true }
            color: Qt.rgba(0, 0, 0, 0.55)

            Rectangle {
                anchors.centerIn: parent
                width: 420
                height: rows.implicitHeight + 36
                radius: Theme.corner(32)
                color: Theme.card
                border.width: 1
                border.color: Qt.alpha(Theme.accent, 0.7)

                Column {
                    id: rows
                    x: 18
                    y: 18
                    width: parent.width - 36
                    spacing: 12

                    Text {
                        text: L.t("Password needed")
                        color: Theme.text
                        font.pixelSize: 16
                        font.bold: true
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: window.flow?.message ?? ""
                        color: Theme.text
                        font.pixelSize: 13
                    }
                    Rectangle {
                        width: parent.width
                        height: 36
                        radius: Theme.corner(height)
                        color: Theme.field
                        border.width: 1
                        border.color: Theme.line

                        TextInput {
                            id: input
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: window.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                            color: Theme.text
                            font.pixelSize: 15
                            clip: true
                            focus: true
                            onAccepted: {
                                window.flow.submit(text);
                                text = "";
                            }
                            Keys.onEscapePressed: window.flow.cancelAuthenticationRequest()
                            Component.onCompleted: forceActiveFocus()
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        visible: text !== ""
                        text: window.flow?.failed ? L.t("Wrong password. Try again.") : (window.flow?.supplementaryMessage ?? "")
                        color: Theme.warning
                        font.pixelSize: 12
                    }
                    Chips {
                        width: parent.width
                        layoutDirection: Qt.RightToLeft
                        options: [["ok", L.t("Allow"), true], ["cancel", L.t("Cancel"), false]]
                        onChosen: v => {
                            if (v === "cancel")
                                window.flow.cancelAuthenticationRequest();
                            else
                                input.accepted();
                        }
                    }
                }
            }
        }
    }
}
