// Caffeine keeps the screen on. It runs as a small service, avola-caffeine,
// with "Speakers awake" bound to it, as on KDE.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool on: false
    property bool speakers: false
    property int level: 2
    property string note: ""

    function toggle() { switcher.exec(["avola-caffeine", "toggle"]); }
    function setSpeakers(value) { speaker.exec(["avola-speakers-awake", value ? "on" : "off"]); }
    function setLevel(value) { speaker.exec(["avola-speakers-awake", "level", String(value)]); }
    function play() { note = ""; player.running = true; }
    function refresh() { status.running = true; speakerStatus.running = true; }

    Process { id: switcher; onExited: root.refresh() }
    Process { id: speaker; onExited: root.refresh() }
    Process {
        id: status
        command: ["avola-caffeine", "status"]
        stdout: StdioCollector { onStreamFinished: root.on = text.trim() === "on" }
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
            onStreamFinished: root.note = text.trim() === "played" ? "Played. Did you hear it?"
                : text.trim() === "none" ? "No Bluetooth speaker is connected." : "The speaker did not play it."
        }
    }
    Timer { running: true; repeat: true; triggeredOnStart: true; interval: 30000; onTriggered: root.refresh() }
}
