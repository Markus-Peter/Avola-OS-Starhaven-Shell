// The drop-down terminal and Claude's.
import QtQuick
import Quickshell

Applet {
    BarButton {
        icon: "bar-terminal"
        onClicked: Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("dropdown-terminal.sh")])
    }
    // Claude in a terminal; PTLA-portal offers it while it is not installed.
    BarButton {
        icon: "bar-chat"
        onClicked: Quickshell.execDetached(["/usr/bin/bash", Quickshell.shellPath("claude-terminal.sh")])
    }
}
