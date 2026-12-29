// Cable and Wi-Fi, through NetworkManager.
import QtQuick
import Quickshell
import Quickshell.Io

Popup {
    id: panel
    applet: "tray"
    side: "right"
    cardWidth: 340
    cardHeight: rows.implicitHeight + 28

    property var networks: []
    property bool radio: false
    property string asking: ""          // the network that waits for its password
    property string message: ""

    function connect(ssid, password) {
        message = "Connecting...";
        connector.password = password;
        connector.command = ["nmcli", "--ask", "device", "wifi", "connect", ssid];
        connector.running = true;
    }

    Process {
        id: connector
        property string password: ""
        stdinEnabled: true
        // The password goes in through the input, never on the command line.
        onStarted: {
            write(password + "\n");
            password = "";
        }
        onExited: code => {
            panel.message = code === 0 ? "Connected" : "Could not connect";
            scan.running = true;
        }
    }
    Process {
        id: switcher
        onExited: state.running = true
    }
    Process {
        id: state
        running: true
        command: ["nmcli", "radio", "wifi"]
        stdout: StdioCollector {
            onStreamFinished: {
                panel.radio = text.trim() === "enabled";
                scan.running = true;
            }
        }
    }
    Process {
        id: scan
        command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const best = {};
                for (const line of text.split("\n")) {
                    const part = line.split(":");
                    const ssid = part.slice(3).join(":").replace(/\\(.)/g, "$1");
                    if (ssid === "")
                        continue;
                    const net = { ssid: ssid, used: part[0] === "*", signal: Number(part[1]), secure: part[2] !== "" };
                    if (!best[ssid] || net.used || net.signal > best[ssid].signal && !best[ssid].used)
                        best[ssid] = net;
                }
                panel.networks = Object.values(best)
                    .sort((a, b) => b.used - a.used || b.signal - a.signal).slice(0, 8);
            }
        }
    }
    Timer { running: true; repeat: true; interval: 10000; onTriggered: scan.running = true }

    Column {
        id: rows
        width: parent.width
        spacing: 6

        Text { text: "Network"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Line {
            label: panel.radio ? "Wi-Fi is on – turn off" : "Wi-Fi is off – turn on"
            onClicked: switcher.exec(["nmcli", "radio", "wifi", panel.radio ? "off" : "on"])
        }
        Repeater {
            model: panel.radio ? panel.networks : []
            Line {
                required property var modelData
                label: modelData.ssid
                detail: (modelData.secure ? "locked  " : "") + modelData.signal + " %"
                on: modelData.used
                // A known network connects at once; an empty answer fails for a new one.
                onClicked: {
                    if (modelData.secure && !modelData.used)
                        panel.asking = modelData.ssid;
                    else
                        panel.connect(modelData.ssid, "");
                }
            }
        }
        Rectangle {
            visible: panel.asking !== ""
            width: parent.width
            height: 32
            radius: Theme.corner(height)
            color: Theme.field
            TextInput {
                id: secret
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: Theme.text
                font.pixelSize: 13
                clip: true
                onVisibleChanged: if (visible) forceActiveFocus()
                onAccepted: {
                    panel.connect(panel.asking, text);
                    text = "";
                    panel.asking = "";
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: secret.text === ""
                    text: "Password for " + panel.asking
                    textFormat: Text.PlainText
                    color: Theme.text
                    opacity: 0.45
                    font.pixelSize: 12
                }
            }
        }
        Text {
            visible: panel.message !== ""
            text: panel.message
            color: Theme.warning
            font.pixelSize: 11
        }
    }
}
