// The resting screen: black, for the screensaver with the time wandering.
// Any input ends it, no password.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: saver
    required property var shell

    WlrLayershell.namespace: "avola-saver"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Column {
        id: face
        visible: saver.shell.resting === "saver"
        opacity: 0.7
        x: saver.width * 0.4
        y: saver.height * 0.4
        Behavior on x { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
        Behavior on y { NumberAnimation { duration: 4000; easing.type: Easing.InOutSine } }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, Settings.timeFormat)
            color: Theme.accent
            font.pixelSize: 80
            font.bold: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.date.toLocaleDateString(Qt.locale("de_AT"), "dddd, d. MMMM")
            color: Theme.text
            font.pixelSize: 18
        }
    }
    Timer {
        running: true
        repeat: true
        interval: 12000
        onTriggered: {
            face.x = Math.random() * Math.max(0, saver.width - face.width);
            face.y = Math.random() * Math.max(0, saver.height - face.height);
        }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: saver.shell.wake("key")
    }
    MouseArea {
        property point first: Qt.point(-1, -1)
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        onClicked: saver.shell.wake("click")
        onPositionChanged: mouse => {
            if (first.x < 0)
                first = Qt.point(mouse.x, mouse.y);
            else if (Math.abs(mouse.x - first.x) + Math.abs(mouse.y - first.y) > 8)
                saver.shell.wake("mouse");
        }
    }
}
