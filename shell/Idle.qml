// Lock and sleep after a while, and lock before the computer sleeps.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: idle
    required property var shell

    // Programs that play a video hold all three back (awake.py). When the
    // video ends, the minutes count from the beginning.
    property int held: 0
    Process {
        id: awake
        running: true
        stdinEnabled: true
        command: ["/usr/bin/python3", "-I", Quickshell.shellPath("awake.py")]
        stdout: SplitParser { onRead: line => idle.held = Number(line) || 0 }
        onExited: { idle.held = 0; again.restart(); }
    }
    Timer { id: again; interval: 10000; onTriggered: awake.running = true }

    component Waiting: IdleMonitor {
        property bool wanted: false
        property int minutes: 1
        // After a change of its time a running monitor never reports again
        // (Quickshell 0.3.2), so it is switched off and on.
        property bool fresh: true
        enabled: wanted && fresh && idle.held === 0
        timeout: Math.max(1, minutes) * 60
        respectInhibitors: true
        onTimeoutChanged: { fresh = false; Qt.callLater(() => fresh = true); }
    }

    // At home, with Caffeine on: the screen rests, no password to come back.
    // Only real input on the black screen ends it (Saver.qml): Hyprland also
    // calls it activity when the focus changes, and our own screen does that.
    Waiting {
        wanted: Caffeine.on && Settings.caffeineScreen !== "on"
        minutes: Settings.caffeineAfter
        // Written to the log, to find out why the rest sometimes does not come.
        onEnabledChanged: console.info("rest: waiting", enabled, timeout, "s")
        onIsIdleChanged: {
            console.info("rest: no input", isIdle);
            if (isIdle && idle.shell.resting === "")
                idle.shell.rest(Settings.caffeineScreen);
        }
    }
    Waiting {
        wanted: Settings.lockAfter > 0 && !Caffeine.on
        minutes: Settings.lockAfter
        onIsIdleChanged: if (isIdle) idle.shell.lock()
    }
    Waiting {
        wanted: Settings.sleepAfter > 0 && !Caffeine.on
        minutes: Settings.sleepAfter
        onIsIdleChanged: if (isIdle) Quickshell.execDetached(["systemctl", "suspend"])
    }

    // Holds sleep back for a moment, so the lock is there first.
    Process {
        id: hold
        running: true
        command: ["systemd-inhibit", "--what=sleep", "--mode=delay", "--who=Avola",
            "--why=Lock the screen first", "sleep", "infinity"]
    }
    Timer { id: release; interval: 1000; onTriggered: hold.running = false }

    Process {
        running: true
        command: ["gdbus", "monitor", "--system", "--dest", "org.freedesktop.login1",
            "--object-path", "/org/freedesktop/login1"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes("PrepareForSleep (true")) {
                    idle.shell.lock();
                    release.restart();
                } else if (line.includes("PrepareForSleep (false")) {
                    hold.running = true;
                }
            }
        }
    }
}
