// Messages from programs, at the top right.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland

Scope {
    id: root

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        onNotification: notification => {
            // Do not disturb: only urgent messages get through.
            notification.tracked = !Settings.dnd || notification.urgency === NotificationUrgency.Critical;
            if (notification.tracked)
                Sounds.play(notification.urgency === NotificationUrgency.Critical ? "dialog-warning" : "message-new-instant");
        }
    }

    LazyLoader {
        active: server.trackedNotifications.values.length > 0

        PanelWindow {
            WlrLayershell.namespace: "avola-notifications"
            WlrLayershell.layer: WlrLayer.Overlay
            anchors { top: true; right: true }
            margins { top: 8; right: Theme.sideGap }
            implicitWidth: 340
            implicitHeight: Math.max(1, list.height)
            color: "transparent"

            Column {
                id: list
                width: parent.width
                spacing: 8

                Repeater {
                    model: server.trackedNotifications.values

                    Rectangle {
                        id: card
                        required property var modelData
                        // Our own helper programs speak English; the word book knows their sentences.
                        readonly property bool ours: [L.t("Avola"), "Avola apps", "avola-app", L.t("Dictation")].includes(modelData.appName)
                        width: list.width
                        height: texts.height + 20
                        radius: Theme.corner(32)
                        color: Theme.card
                        border.width: 1
                        border.color: modelData.urgency === NotificationUrgency.Critical
                            ? Theme.warning : Qt.alpha(Theme.accent, 0.7)

                        Column {
                            id: texts
                            x: 14
                            y: 10
                            width: parent.width - 28
                            spacing: 3
                            Text {
                                width: parent.width
                                text: card.ours ? L.said(card.modelData.summary) : card.modelData.summary
                                textFormat: Text.PlainText
                                color: Theme.text
                                font.pixelSize: 13
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                visible: text !== ""
                                text: card.ours ? L.said(card.modelData.body) : card.modelData.body
                                textFormat: Text.PlainText
                                color: Theme.text
                                opacity: 0.8
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                                maximumLineCount: 4
                                elide: Text.ElideRight
                            }
                        }
                        // A click takes the message away.
                        MouseArea { anchors.fill: parent; onClicked: card.modelData.dismiss() }
                        Timer {
                            running: card.modelData.urgency !== NotificationUrgency.Critical
                            // Programs give the time in thousandths of a second.
                            interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 6000
                            onTriggered: card.modelData.expire()
                        }
                    }
                }
            }
        }
    }
}
