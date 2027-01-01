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

        Line { label: L.t("Lock"); onClicked: panel.shell.lock() }
        Line { label: L.t("Sleep"); onClicked: panel.run("sleep", ["systemctl", "suspend"], false) }
        Repeater {
            model: [[L.t("Log out"), ["hyprctl", "dispatch", "hl.dsp.exit()"]],
                    [L.t("Restart"), ["systemctl", "reboot"]],
                    [L.t("Shut down"), ["systemctl", "poweroff"]]]
            Line {
                required property var modelData
                label: modelData[0]
                detail: panel.armed === modelData[0] ? L.t("click again") : ""
                colour: panel.armed === modelData[0] ? Theme.warning : Theme.text
                onClicked: panel.run(modelData[0], modelData[1], true)
            }
        }
    }
}
