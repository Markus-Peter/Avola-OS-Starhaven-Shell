// The theme's sounds, when "Sounds" is on.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function play(name) {
        if (Settings.sounds)
            Quickshell.execDetached(["pw-play", Theme.soundDir + "/" + name + ".oga"]);
    }
}
