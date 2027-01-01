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
    property string more: ""            // the known network whose "Forget" is open
    property bool hiding: false         // typing the name of a hidden network

    property var known: []              // names of the saved connections

    // A new network without its password, or with a wrong one, must not leave anything waiting.
    function connect(ssid, password, hidden) {
        if (connector.running)
            return;
        more = "";
        connector.hidden = hidden === true;
        message = L.t("Connecting...");
        connector.ssid = ssid;
        connector.password = password;
        connector.asked = 0;
        connector.command = ["nmcli", "--wait", "30"].concat(password !== "" ? ["--ask"] : [], ["device", "wifi", "connect", ssid], hidden ? ["hidden", "yes"] : []);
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
        property bool hidden: false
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
                panel.message = L.t("Connected");
                hiddenName.text = "";
            } else if (net && net.secure) {
                // A saved network whose password has changed comes here too.
                panel.message = asked > 1 ? L.t("Wrong password, please try again") : typed ? L.t("That did not work. Is the password right?") : L.t("Please type the password");
                panel.asking = ssid;
                if (typed)
                    forget.exec(["nmcli", "connection", "delete", "id", ssid]);
            } else {
                panel.message = hidden ? L.t("Could not connect. Are the name and the password right?") : L.t("Could not connect");
                // Only what this try left behind, never a network that was known before.
                if (hidden && panel.known.indexOf(ssid) < 0)
                    forget.exec(["nmcli", "connection", "delete", "id", ssid]);
            }
            saved.running = true;
            scan.running = true;
        }
    }
    function forgetNet(ssid) {
        more = "";
        message = L.t("\u201c%1\u201d is forgotten", ssid);
        forget.exec(["nmcli", "connection", "delete", "id", ssid]);
    }
    // What nmcli saved with a wrong password, or what you no longer want.
    Process {
        id: forget
        onExited: { saved.running = true; scan.running = true; }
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

        Text { text: L.t("Network"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Line {
            label: panel.radio ? L.t("Wi-Fi is on – turn off") : L.t("Wi-Fi is off – turn on")
            onClicked: switcher.exec(["nmcli", "radio", "wifi", panel.radio ? "off" : "on"])
        }
        Repeater {
            model: panel.radio ? panel.networks : []
            Column {
                id: net
                required property var modelData
                readonly property bool known: panel.known.includes(modelData.ssid)
                width: rows.width
                Line {
                    label: net.modelData.ssid
                    detail: (net.modelData.secure ? L.t("locked") + "  " : "") + net.modelData.signal + " %" + (net.known ? "      " : "")
                    on: net.modelData.used
                    // A known network connects at once, a new one asks for its password.
                    onClicked: panel.choose(net.modelData)
                    Text {
                        visible: net.known
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\u22ef"
                        color: Theme.text
                        font.pixelSize: 15
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -7
                            onClicked: panel.more = panel.more === net.modelData.ssid ? "" : net.modelData.ssid
                        }
                    }
                }
                Line {
                    visible: panel.more === net.modelData.ssid
                    label: "    " + L.t("Forget this network")
                    colour: Theme.warning
                    onClicked: panel.forgetNet(net.modelData.ssid)
                }
            }
        }
        Line {
            visible: panel.radio
            label: L.t("Hidden network\u2026")
            on: panel.hiding
            onClicked: { panel.hiding = !panel.hiding; panel.asking = ""; panel.message = ""; }
        }
        Column {
            visible: panel.radio && panel.hiding
            width: parent.width
            spacing: 6
            function go() {
                if (hiddenName.text === "")
                    return;
                panel.connect(hiddenName.text, hiddenSecret.text, true);
                hiddenSecret.text = "";
                panel.hiding = false;
            }
            onVisibleChanged: if (visible) (hiddenName.text === "" ? hiddenName : hiddenSecret).grab()
            Field { id: hiddenName; width: parent.width; hint: L.t("Name of the network"); onAccepted: hiddenSecret.grab() }
            Field { id: hiddenSecret; width: parent.width; hint: L.t("Password (empty if it has none)"); secret: true; onAccepted: parent.go() }
            PushButton { text: L.t("Connect"); onClicked: parent.go() }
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
                    text: L.t("Password for %1", panel.asking)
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
