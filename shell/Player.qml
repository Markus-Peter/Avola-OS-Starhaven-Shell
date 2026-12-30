// The player that was used last, in whatever program it is.
pragma Singleton
import QtQml.Models
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    property var last: null
    readonly property var all: Mpris.players.values
    readonly property var current: all.find(p => p.isPlaying && p === last) ?? all.find(p => p.isPlaying)
        ?? (all.includes(last) ? last : all[0]) ?? null

    Instantiator {
        model: Mpris.players
        Connections {
            required property var modelData
            target: modelData
            function onPlaybackStateChanged() {
                if (modelData.isPlaying)
                    root.last = modelData;
            }
        }
    }
}
