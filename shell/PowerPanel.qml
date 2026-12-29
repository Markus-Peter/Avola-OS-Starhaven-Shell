// Super+Escape. Log out, restart and shut down want a second click.
import QtQuick
import Quickshell

Popup {
    id: panel
    centred: true
    cardWidth: 260
    cardHeight: rows.implicitHeight + 28

    property string armed: ""

    function run(name, command, twice) {
        if (twice && armed !== name) {
            armed = name;
            return;
        }
        shell.open = "";
        Quickshell.execDetached(command);
    }

    Column {
        id: rows
        width: parent.width
        spacing: 6

        Line { label: "Lock"; onClicked: panel.shell.lock() }
        Line { label: "Sleep"; onClicked: panel.run("sleep", ["systemctl", "suspend"], false) }
        Repeater {
            model: [["Log out", ["hyprctl", "dispatch", "hl.dsp.exit()"]],
                    ["Restart", ["systemctl", "reboot"]],
                    ["Shut down", ["systemctl", "poweroff"]]]
            Line {
                required property var modelData
                label: modelData[0]
                detail: panel.armed === modelData[0] ? "click again" : ""
                colour: panel.armed === modelData[0] ? Theme.warning : Theme.text
                onClicked: panel.run(modelData[0], modelData[1], true)
            }
        }
    }
}
