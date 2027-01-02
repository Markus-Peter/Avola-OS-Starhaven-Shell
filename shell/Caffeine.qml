// Caffeine keeps the screen on. It runs as a small service, avola-caffeine,
// with "Speakers awake" bound to it, as on KDE.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool on: false
    property real until: 0          // seconds since 1970, 0 = no end
    property bool speakers: false
    property int level: 2
    property string note: ""

    function toggle() { switcher.exec(["avola-caffeine", "toggle"]); }
    function off() { switcher.exec(["avola-caffeine", "off"]); }
    // 0 minutes: until switched off.
    function start(minutes) {
        switcher.exec(minutes > 0 ? ["avola-caffeine", "on", String(minutes)] : ["avola-caffeine", "on"]);
    }
    function lasting(minutes) {
        const hours = Math.floor(minutes / 60), rest = minutes % 60;
        return hours === 0 ? rest + " " + L.t("min") : hours + " " + L.t("h") + (rest ? " " + rest + " " + L.t("min") : "");
    }
    function setSpeakers(value) { speaker.exec(["avola-speakers-awake", value ? "on" : "off"]); }
    function setLevel(value) { speaker.exec(["avola-speakers-awake", "level", String(value)]); }
    function play() { note = ""; player.running = true; }
    function refresh() { status.running = true; speakerStatus.running = true; }

    Process { id: switcher; onExited: root.refresh() }
    Process { id: speaker; onExited: root.refresh() }
    Process {
        id: status
        command: ["avola-caffeine", "until"]
        stdout: StdioCollector {
            onStreamFinished: {
                const end = text.trim();
                root.on = end !== "";
                root.until = Number(end) || 0;
            }
        }
    }
    Process {
        id: speakerStatus
        command: ["avola-speakers-awake", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(text);
                    root.speakers = s.on === true;
                    root.level = s.level;
                } catch (e) {}
            }
        }
    }
    Process {
        id: player
        command: ["avola-speakers-awake", "play"]
        stdout: StdioCollector {
            onStreamFinished: root.note = text.trim() === "played" ? L.t("Played. Did you hear it?")
                : text.trim() === "none" ? L.t("No Bluetooth speaker is connected.") : L.t("The speaker did not play it.")
        }
    }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 30000; onTriggered: root.refresh() }
}
