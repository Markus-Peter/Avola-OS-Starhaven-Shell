// Volume, microphone and where the sound goes.
import QtQuick
import Quickshell.Services.Pipewire

Popup {
    id: panel
    applet: "tray"
    side: "right"
    cardWidth: 320
    cardHeight: rows.implicitHeight + 28

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)

    readonly property var inputs: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio)
    // Programs that are playing now.
    readonly property var playing: Pipewire.nodes.values.filter(n => !n.isSink && n.isStream && n.audio)

    PwObjectTracker { objects: panel.outputs.concat(panel.inputs, panel.playing) }

    Column {
        id: rows
        width: parent.width
        spacing: 8

        Slider {
            visible: !!panel.sink?.audio
            title: "Volume"
            value: Math.round((panel.sink?.audio?.volume ?? 0) * 100)
            onMoved: v => {
                panel.sink.audio.volume = v / 100;
                tick.restart();
            }
            Timer { id: tick; interval: 200; onTriggered: Sounds.play("audio-volume-change") }
        }
        Line {
            visible: !!panel.sink?.audio
            label: panel.sink?.audio?.muted ? "Sound is off – turn on" : "Turn sound off"
            onClicked: panel.sink.audio.muted = !panel.sink.audio.muted
        }
        Line {
            visible: !!panel.source?.audio
            label: panel.source?.audio?.muted ? "Microphone is off – turn on" : "Turn microphone off"
            onClicked: panel.source.audio.muted = !panel.source.audio.muted
        }
        Text { text: "Play on"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Repeater {
            model: panel.outputs
            Line {
                required property var modelData
                label: modelData.description || modelData.name
                on: panel.sink === modelData
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        Text {
            visible: panel.outputs.length === 0
            text: "No sound device found"
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 12
        }
        Text { visible: panel.inputs.length > 0; text: "Microphone"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Slider {
            visible: !!panel.source?.audio
            title: "Microphone level"
            value: Math.round((panel.source?.audio?.volume ?? 0) * 100)
            onMoved: v => panel.source.audio.volume = v / 100
        }
        Repeater {
            model: panel.inputs
            Line {
                required property var modelData
                label: modelData.description || modelData.name
                on: panel.source === modelData
                onClicked: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
        Text { visible: panel.playing.length > 0; text: "Programs"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Repeater {
            model: panel.playing
            Slider {
                required property var modelData
                title: modelData.properties["application.name"] || modelData.description || modelData.name
                value: Math.round((modelData.audio?.volume ?? 0) * 100)
                onMoved: v => modelData.audio.volume = v / 100
            }
        }
    }
}
