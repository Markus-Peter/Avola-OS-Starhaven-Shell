// The lock screen. It opens again only with the user's password.
import QtQuick
import Quickshell
import Quickshell.Services.Pam
import Quickshell.Wayland

Scope {
    id: root
    property alias locked: session.locked
    property string password: ""
    property string message: ""

    function submit() {
        if (pam.active || password === "")
            return;
        message = "";
        pam.start();
    }

    PamContext {
        id: pam
        onPamMessage: {
            if (responseRequired)
                respond(root.password);
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success)
                session.locked = false;
            else
                root.message = "Wrong password";
        }
    }

    WlSessionLock {
        id: session

        WlSessionLockSurface {
            color: Theme.desktop

            Image {
                anchors.fill: parent
                source: Qt.resolvedUrl("wallpapers/shockwave-dark.jpg")
                fillMode: Image.PreserveAspectCrop
                opacity: 0.6
            }

            SystemClock { id: clock; precision: SystemClock.Minutes }

            Column {
                anchors.centerIn: parent
                spacing: 14

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.text
                    font.pixelSize: 72
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: clock.date.toLocaleDateString(Qt.locale("de_AT"), "dddd, d. MMMM")
                    color: Theme.text
                    font.pixelSize: 16
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 300
                    height: 40
                    radius: Theme.corner(height)
                    color: Theme.field
                    border.width: 1
                    border.color: Qt.alpha(Theme.accent, 0.7)

                    TextInput {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.text
                        font.pixelSize: 16
                        clip: true
                        focus: true
                        enabled: !pam.active
                        text: root.password
                        onTextChanged: root.password = text
                        onAccepted: root.submit()
                        onEnabledChanged: if (enabled) forceActiveFocus()
                        Component.onCompleted: forceActiveFocus()

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: parent.text === ""
                            text: pam.active ? "Checking..." : "Password"
                            color: Theme.text
                            opacity: 0.45
                            font.pixelSize: 14
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.message
                    color: Theme.warning
                    font.pixelSize: 13
                }
            }
        }
    }
}
