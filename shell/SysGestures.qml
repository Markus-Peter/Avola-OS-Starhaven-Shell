// Touchpad gestures: pick one, see the fingers move, choose what it starts.
import QtQuick

Column {
    id: page
    signal say(string text)
    spacing: 12

    property int fingers: 3
    property string move: "side"
    readonly property var fixed: ({ scroll: ["Up, down, sideways", "Scrolls"], pinch: ["Pinch or spread", "Zooms a page or picture"], tap: ["Tap", "Right click"] })
    onFingersChanged: move = fingers === 2 ? "scroll" : "side"

    Item {
        width: parent.width
        height: 26
        Chips {
            width: 300
            options: [2, 3, 4].map(n => [n, n + " fingers", page.fingers === n])
            onChosen: v => page.fingers = v
        }
        Chips {
            anchors.right: parent.right
            width: 110
            layoutDirection: Qt.RightToLeft
            options: [["on", Settings.gesturesOn ? "Gestures on" : "Gestures off", Settings.gesturesOn]]
            onChosen: {
                Settings.gesturesOn = !Settings.gesturesOn;
                page.say(Settings.gesturesOn ? "Gestures are on." : "Only scrolling, zooming in apps and the right click work now.");
            }
        }
    }

    Row {
        width: parent.width
        spacing: 14
        opacity: Settings.gesturesOn || page.fingers === 2 ? 1 : 0.4
        Column {
            width: (parent.width - 14) * 0.55
            spacing: 4
            Repeater {
                model: page.fingers === 2 ? Object.keys(page.fixed) : Object.keys(Gestures.moves)
                Rectangle {
                    id: line
                    required property string modelData
                    readonly property bool on: page.move === modelData
                    width: parent.width
                    height: 42
                    radius: Theme.corner(24)
                    color: on ? Theme.accent : Theme.field
                    Column {
                        x: 12
                        width: parent.width - 24
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: page.fingers === 2 ? (page.fixed[line.modelData]?.[0] ?? "") : (Gestures.moves[line.modelData] ?? "")
                            color: line.on ? Theme.accentText : Theme.text
                            font.pixelSize: 12
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: page.fingers === 2 ? (page.fixed[line.modelData]?.[1] ?? "") : (Gestures.names[Gestures.of(page.fingers, line.modelData)] ?? "")
                            color: line.on ? Theme.accentText : Theme.text
                            opacity: line.on ? 1 : 0.65
                            font.pixelSize: 11
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: page.move = line.modelData }
                }
            }
        }
        // The touchpad.
        Rectangle {
            id: pad
            width: (parent.width - 14) * 0.45
            height: 180
            radius: Theme.corner(24)
            color: Theme.desktop
            border.width: 1
            border.color: Theme.line
            clip: true
            property real way: 0.5      // 0 at the start of the movement, 1 at its end
            SequentialAnimation on way {
                running: Settings.animations && pad.visible
                loops: Animation.Infinite
                NumberAnimation { from: 0; to: 0; duration: 300 }
                NumberAnimation { from: 0; to: 1; duration: 900; easing.type: Easing.InOutQuad }
                NumberAnimation { from: 1; to: 1; duration: 500 }
            }
            Repeater {
                model: page.fingers
                Rectangle {
                    required property int index
                    readonly property real off: index - (page.fingers - 1) / 2
                    readonly property real turn: index / page.fingers * 2 * Math.PI - Math.PI / 2
                    readonly property bool pinch: page.move === "pinch"
                    readonly property real far: (pad.way - 0.5) * 80
                    width: 22
                    height: 22
                    radius: 11
                    color: Theme.accent
                    border.width: 2
                    border.color: Qt.lighter(Theme.accent, 1.5)
                    opacity: page.move === "tap" ? (pad.way > 0.4 && pad.way < 0.95 ? 1 : 0.25) : 1
                    x: pad.width / 2 - 11 + (pinch ? Math.cos(turn) * (16 + pad.way * 40) : off * 34 - (page.move === "side" ? far : 0))
                    y: pad.height / 2 - 11 + (pinch ? Math.sin(turn) * (16 + pad.way * 40)
                        : Math.abs(off) * 7 + (page.move === "up" || page.move === "scroll" ? -far : page.move === "down" ? far : 0))
                }
            }
        }
    }

    Text {
        text: page.fingers === 2 ? "Two fingers belong to your apps" : page.fingers + " fingers, " + (Gestures.moves[page.move] ?? "").toLowerCase() + ", starts:"
        color: Theme.text
        font.pixelSize: 13
        font.bold: true
    }
    Text {
        visible: page.fingers === 2
        width: parent.width
        wrapMode: Text.WordWrap
        text: "They scroll and zoom inside a window, so Avola leaves them alone."
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    Chips {
        visible: page.fingers !== 2
        width: parent.width
        options: page.fingers === 2 ? [] : (Gestures.fits[page.move] ?? []).map(a => [a, Gestures.names[a], Gestures.of(page.fingers, page.move) === a])
        onChosen: v => {
            Gestures.choose(page.fingers, page.move, v);
            page.say("Saved. Try it on your touchpad right away.");
        }
    }
    PushButton {
        visible: page.fingers !== 2
        text: "Avola's choice"
        onClicked: { Gestures.reset(); page.say("Avola's own choice is back, for all gestures."); }
    }
}
