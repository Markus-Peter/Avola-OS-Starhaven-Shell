// The drop-down terminal. Claude CLI is not in the image yet.
import QtQuick
import Quickshell

Applet {
    BarButton {
        icon: "bar-terminal"
        onClicked: Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("dropdown-terminal.sh")])
    }
    BarButton { icon: "bar-chat"; usable: false }
}
