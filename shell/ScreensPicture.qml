// The screens as they stand on the desk. Drag one; it clicks to the side of another.
// Nothing happens on the real screens before "Use this arrangement".
import QtQuick
import Quickshell

Column {
    id: desk
    property string selected            // the name of the chosen screen
    signal chosen(string name)

    // One place for each of Screens.monitors. Moved here first, tried later.
    property var places: []
    property bool moved: false
    property string message: ""

    function reset() {
        places = Screens.monitors.map(m => Screens.area(m));
        moved = false;
    }
    function put(i, x, y) {
        const next = Screens.dropped(places, i, x, y);
        places = next;
        moved = next.some((p, n) => { const m = Screens.monitors[n]; return p.x !== m.x || p.y !== m.y; });
        const me = next[i], others = next.map((p, n) => n).filter(n => n !== i && Screens.touch(me, next[n]));
        if (others.length === 0)
            return;
        const o = next[others[0]];
        const where = me.x + me.w <= o.x + 2 ? L.t("%1 stands left of %2.", "%1", "%2") : me.x >= o.x + o.w - 2 ? L.t("%1 stands right of %2.", "%1", "%2")
            : me.y < o.y ? L.t("%1 stands above %2.", "%1", "%2") : L.t("%1 stands below %2.", "%1", "%2");
        message = L.fill(where, [Screens.labelOf(Screens.monitors[i]), Screens.labelOf(Screens.monitors[others[0]])])
            + " " + (moved ? L.t("Press \"Use this arrangement\" to try it.") : L.t("That is how it is now."));
    }
    // With the arrow keys: to that side of the nearest screen.
    function step(dx, dy) {
        const i = Screens.monitors.findIndex(m => m.name === selected), me = places[i];
        if (!me)
            return;
        const far = o => Math.hypot(o.x + o.w / 2 - me.x - me.w / 2, o.y + o.h / 2 - me.y - me.h / 2);
        const o = places.filter((p, n) => n !== i).sort((a, b) => far(a) - far(b))[0];
        if (o)
            put(i, dx < 0 ? o.x - me.w : dx > 0 ? o.x + o.w : me.x, dy < 0 ? o.y - me.h : dy > 0 ? o.y + o.h : dx !== 0 ? o.y + o.h - me.h : me.y);
    }

    spacing: 8
    Component.onCompleted: reset()
    Connections {
        target: Screens
        function onMonitorsChanged() { desk.reset(); }
        function onPendingChanged() { desk.message = ""; }
    }

    Rectangle {
        id: picture
        width: parent.width
        height: 210
        radius: Theme.corner(24)
        color: Theme.desktop
        border.width: 1
        border.color: Theme.line
        clip: true

        readonly property real x0: Math.min(...desk.places.map(p => p.x))
        readonly property real y0: Math.min(...desk.places.map(p => p.y))
        readonly property real wide: Math.max(...desk.places.map(p => p.x + p.w)) - x0
        readonly property real high: Math.max(...desk.places.map(p => p.y + p.h)) - y0
        readonly property real k: desk.places.length > 0 ? Math.min((width - 100) / wide, (height - 40) / high) : 1

        Item {
            id: boxes
            anchors.fill: parent
            Keys.onLeftPressed: desk.step(-1, 0)
            Keys.onRightPressed: desk.step(1, 0)
            Keys.onUpPressed: desk.step(0, -1)
            Keys.onDownPressed: desk.step(0, 1)

            Repeater {
                model: desk.places.length
                Rectangle {
                    id: box
                    required property int index
                    readonly property var place: desk.places[index]
                    readonly property var monitor: Screens.monitors[index]
                    readonly property bool on: area.pressed || monitor?.name === desk.selected
                    readonly property bool first: monitor?.name === (Quickshell.screens.find(s => Settings.isMain(s))?.name ?? "")
                    property real dx: 0
                    property real dy: 0
                    x: (picture.width - picture.wide * picture.k) / 2 + ((place?.x ?? 0) - picture.x0) * picture.k + dx
                    y: (picture.height - picture.high * picture.k) / 2 + ((place?.y ?? 0) - picture.y0) * picture.k + dy
                    z: area.pressed ? 2 : on ? 1 : 0
                    width: (place?.w ?? 0) * picture.k - 2
                    height: (place?.h ?? 0) * picture.k - 2
                    radius: Math.min(8, Theme.corner(16))
                    color: on ? Theme.mix(Theme.box, Theme.accent, 0.25) : Theme.box
                    border.width: on ? 2 : 1
                    border.color: on ? Theme.accent : Theme.line

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: box.index + 1
                            color: Theme.text
                            font.pixelSize: 20
                            font.bold: true
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: (box.first ? "\u2605 " : "") + (box.monitor ? Screens.labelOf(box.monitor) : "")
                            color: Theme.text
                            font.pixelSize: 11
                        }
                    }
                    MouseArea {
                        id: area
                        property point from
                        anchors.fill: parent
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        onPressed: mouse => {
                            from = mapToItem(picture, mouse.x, mouse.y);
                            boxes.forceActiveFocus();
                        }
                        onPositionChanged: mouse => {
                            const at = mapToItem(picture, mouse.x, mouse.y);
                            box.dx = at.x - from.x;
                            box.dy = at.y - from.y;
                        }
                        onReleased: {
                            const dx = box.dx / picture.k, dy = box.dy / picture.k, far = Math.hypot(box.dx, box.dy) > 4;
                            box.dx = box.dy = 0;
                            // Only now: another screen has more or fewer choices below, and the menu grows or shrinks.
                            desk.chosen(box.monitor.name);
                            if (far)
                                desk.put(box.index, box.place.x + dx, box.place.y + dy);
                        }
                        onCanceled: box.dx = box.dy = 0
                    }
                }
            }
        }
    }

    Item {
        width: parent.width
        height: use.height
        Row {
            spacing: 8
            PushButton { text: L.t("Show numbers"); onClicked: Screens.showNumbers() }
            PushButton {
                text: L.t("Make main screen")
                onClicked: {
                    const m = Screens.monitors.find(m => m.name === desk.selected);
                    if (!m)
                        return;
                    Screens.makeMain(m);
                    desk.message = L.t("%1 is the main screen now.", Screens.labelOf(m));
                }
            }
        }
        PushButton {
            id: use
            anchors.right: parent.right
            strong: desk.moved
            text: L.t("Use this arrangement")
            onClicked: {
                if (desk.moved)
                    Screens.arrange(desk.places);
                else
                    desk.message = L.t("The screens already stand like this. Drag one to another side first.");
            }
        }
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: desk.message !== "" ? desk.message : L.t("Drag the screens the way they stand on your desk.")
        color: desk.message !== "" ? Theme.warning : Theme.text
        opacity: desk.message !== "" ? 1 : 0.6
        font.pixelSize: 11
    }
}
