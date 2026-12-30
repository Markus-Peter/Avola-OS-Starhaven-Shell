// Lock and sleep after a while, and lock before the computer sleeps.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: idle
    required property var shell

    // At home, with Caffeine on: the screen rests, no password to come back.
    // Only real input on the black screen ends it (Saver.qml): Hyprland also
    // calls it activity when the focus changes, and our own screen does that.
    IdleMonitor {
        enabled: Caffeine.on && Settings.caffeineScreen !== "on"
        timeout: Math.max(1, Settings.caffeineAfter) * 60
        respectInhibitors: true
        // Written to the log, to find out why the rest sometimes does not come.
        onEnabledChanged: console.info("rest: waiting", enabled, timeout, "s")
        onIsIdleChanged: {
            console.info("rest: no input", isIdle);
            if (isIdle && idle.shell.resting === "")
                idle.shell.rest(Settings.caffeineScreen);
        }
    }

    IdleMonitor {
        enabled: Settings.lockAfter > 0 && !Caffeine.on
        timeout: Math.max(1, Settings.lockAfter) * 60
        respectInhibitors: true     // a running video keeps the screen open
        onIsIdleChanged: if (isIdle) idle.shell.lock()
    }
    IdleMonitor {
        enabled: Settings.sleepAfter > 0 && !Caffeine.on
        timeout: Math.max(1, Settings.sleepAfter) * 60
        respectInhibitors: true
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
