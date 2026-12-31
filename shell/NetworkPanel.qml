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

    property var known: []              // names of the saved connections

    // A new network without its password, or with a wrong one, must not leave anything waiting.
    function connect(ssid, password) {
        if (connector.running)
            return;
        message = "Connecting...";
        connector.ssid = ssid;
        connector.password = password;
        connector.asked = 0;
        connector.command = ["nmcli", "--wait", "30"].concat(password !== "" ? ["--ask"] : [], ["device", "wifi", "connect", ssid]);
        connector.running = true;
    }
    function choose(net) {
        message = "";
        asking = "";
        if (net.secure && !net.used && known.indexOf(net.ssid) < 0)
            asking = net.ssid;
        else
            connect(net.ssid, "");
    }

    Process {
        id: connector
        property string ssid: ""
        property string password: ""
        property bool typed: false
        property int asked: 0
        stdinEnabled: true
        // After a wrong password nmcli asks again, and would wait for an answer. Each question
        // names "802-11-wireless-security" and has no end of line, so that name is the mark.
        stdout: SplitParser {
            splitMarker: "802-11-wireless-security"
            onRead: {
                if (++connector.asked > 1)
                    connector.running = false;
            }
        }
        // The password goes in through the input, never on the command line.
        onStarted: {
            typed = password !== "";
            if (typed)
                write(password + "\n");
            password = "";
        }
        onExited: code => {
            const net = panel.networks.find(n => n.ssid === ssid);
            if (code === 0) {
                panel.message = "Connected";
            } else if (net && net.secure) {
                // A saved network whose password has changed comes here too.
                panel.message = asked > 1 ? "Wrong password, please try again" : typed ? "That did not work. Is the password right?" : "Please type the password";
                panel.asking = ssid;
                if (typed)
                    forget.exec(["nmcli", "connection", "delete", "id", ssid]);
            } else {
                panel.message = "Could not connect";
            }
            saved.running = true;
            scan.running = true;
        }
    }
    // What nmcli saved with a wrong password.
    Process {
        id: forget
        onExited: saved.running = true
    }
    Process {
        id: saved
        running: true
        command: ["nmcli", "-t", "-f", "TYPE,NAME", "connection"]
        stdout: StdioCollector {
            onStreamFinished: panel.known = text.split("\n").filter(l => l.startsWith("802-11-wireless:"))
                .map(l => l.slice(16).replace(/\\(.)/g, "$1"))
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
                // A known network connects at once, a new one asks for its password.
                onClicked: panel.choose(modelData)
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
                    if (text === "")
                        return;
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
