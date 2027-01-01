// New Bluetooth devices: pairs them and answers BlueZ's questions (see bluetooth-agent.py).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

Singleton {
    id: root

    property bool ready: false          // BlueZ knows our agent
    property string wanted: ""          // the device you clicked
    property string failed: ""          // the one that did not work
    property var question: null         // { id, kind, name, code }
    property string shown: ""           // a code to type on the new keyboard
    property string shownName: ""

    readonly property var device: Bluetooth.devices.values.find(d => d.address === wanted) ?? null
    function addressOf(path) { return path.slice(-17).replace(/_/g, ":"); }
    function nameOf(address) {
        const d = Bluetooth.devices.values.find(d => d.address === address);
        return d?.name || address;
    }

    function start() { agent.running = true; }
    function pair(device) {
        failed = "";
        wanted = device.address;
        // Trusted without being paired, a device comes back again and again and is refused each time.
        if (device.trusted)
            device.trusted = false;
        device.pair();
        patience.restart();
    }
    function finish(worked) {
        patience.stop();
        if (!worked)
            failed = wanted;
        wanted = "";
        shown = "";
    }
    function answer(yes, text) {
        if (!question)
            return;
        agent.write((text ? "text " + question.id + " " + text : (yes ? "yes " : "no ") + question.id) + "\n");
        // A device that asked by itself: trusted once it is paired.
        if (yes && wanted === "") {
            wanted = question.address;
            patience.restart();
        } else if (!yes && wanted === question.address) {
            finish(true);
        }
        question = null;
    }

    Connections {
        target: root.device
        function onPairedChanged() {
            if (!root.device?.paired)
                return;
            const d = root.device;
            d.trusted = true;
            if (!d.connected)
                d.connect();
            root.finish(true);
        }
        function onPairingChanged() {
            if (root.device && !root.device.pairing && !root.device.paired)
                refused.restart();
        }
    }
    Timer { id: refused; interval: 700; onTriggered: if (root.device && !root.device.pairing && !root.device.paired) root.finish(false) }
    Timer { id: patience; interval: 40000; onTriggered: if (root.wanted !== "") root.finish(false) }
    Timer { id: again; interval: 3000; onTriggered: agent.running = true }

    Process {
        id: agent
        command: ["/usr/bin/python3", "-I", Quickshell.shellPath("bluetooth-agent.py")]
        stdinEnabled: true
        onExited: { root.ready = false; root.question = null; again.restart(); }
        stdout: SplitParser {
            onRead: line => {
                const e = JSON.parse(line);
                if (e.event === "ready") {
                    root.ready = true;
                } else if (e.event === "gone") {
                    root.ready = false;
                } else if (e.event === "end") {
                    root.question = null;
                    root.shown = "";
                } else if (e.event === "show") {
                    root.shown = e.code;
                    root.shownName = root.nameOf(root.addressOf(e.device));
                } else if (e.event === "ask") {
                    const address = root.addressOf(e.device);
                    root.question = { id: e.id, kind: e.kind, address: address, name: root.nameOf(address), code: e.code };
                    // You clicked it yourself a moment ago: no second question.
                    if (e.kind === "allow" && address === root.wanted)
                        root.answer(true);
                } else {
                    console.warn("Bluetooth:", line);
                }
            }
        }
    }
}
