// One side panel: its body, its applets and its apps.
import QtQuick
import Quickshell

Item {
    id: box
    required property var win
    property string key
    property real middle
    readonly property var zone: box.win.layout.zones[key]
    readonly property int size: zone.size
    readonly property real k: size / 34
    property bool revealed: false
    readonly property bool covered: zone.hide === "covered" && box.win.shell.covered(box.win.monitor,
        box.win.rightSide ? box.win.screen.width - box.win.gap - size : box.win.gap,
        box.win.screen.height - box.win.height + y, size, height)
    readonly property bool shown: zone.hide === "always" || revealed || (zone.hide === "covered" && !covered)
    readonly property var hit: shown ? body : strip

    visible: box.win.used(key)
    width: box.win.width
    height: things.implicitHeight + 12
    y: Math.max(0, Math.min(box.win.height - height, box.win.height * middle - height / 2))

    Item {
        id: strip
        width: 2
        height: parent.height
        x: box.win.rightSide ? box.win.width - 2 : 0
    }

    Item {
        id: body
        width: box.shown ? box.win.gap + box.size : 2
        height: parent.height
        x: box.win.rightSide ? box.win.width - width : 0
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered) {
                leave.stop();
                box.revealed = true;
            } else {
                leave.restart();
            }
        }
    }
    Timer { id: leave; interval: 450; onTriggered: box.revealed = false }

    Item {
        id: slide
        width: box.size
        height: parent.height
        x: box.win.rightSide
            ? (box.shown ? box.win.width - box.win.gap - box.size : box.win.width)
            : (box.shown ? box.win.gap : -box.size - box.win.room)
        Behavior on x {
            enabled: Settings.animations
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }

        // On the edge, the corners at the screen edge are cut off.
        GlowBox {
            readonly property int cut: box.win.gap === 0 ? box.size / 2 : 0
            strength: Settings.haloSide
            x: box.win.rightSide ? 0 : -cut
            width: box.size + cut
            height: parent.height
            radius: Theme.corner(box.size)
        }

        Column {
            id: things
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: Settings.applets.map(a => a[0]).filter(a => box.win.layout.at[a] === box.key)
                Slot {
                    required property string modelData
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: modelData
                    shell: box.win.shell
                    barScreen: box.win.screen
                    vertical: true
                    k: box.k
                }
            }
            Repeater {
                model: box.zone.apps
                Rectangle {
                    id: app
                    required property string modelData
                    readonly property var entry: {
                        DesktopEntries.applications.values;
                        return DesktopEntries.byId(modelData);
                    }
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: box.size - 6
                    height: width
                    radius: Theme.corner(height)
                    color: area.containsMouse ? Theme.line : "transparent"
                    Image {
                        anchors.centerIn: parent
                        width: Math.round(box.size * 0.65)
                        height: width
                        sourceSize: Qt.size(width * 2, width * 2)
                        source: Quickshell.iconPath(app.entry?.icon ?? app.modelData, "application-x-executable")
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: Apps.start(app.entry)
                    }
                }
            }
        }
    }
}
