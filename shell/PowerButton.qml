// The first click arms, the second one within 4 seconds does it.
import QtQuick
import Quickshell

BarButton {
    id: power
    required property var command

    onClicked: {
        if (armed) {
            armed = false;
            Quickshell.execDetached(command);
        } else {
            armed = true;
        }
    }

    Timer {
        running: power.armed
        interval: 4000
        onTriggered: power.armed = false
    }
}
