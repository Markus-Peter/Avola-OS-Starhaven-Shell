// One watch: 12 marks, two hands, the time in figures, and a tiny 24-hour dial
// with that city's daylight. No second hand, it changes once a minute.
import QtQuick

Item {
    id: w
    required property var item
    required property var pal
    property bool editing: false
    property real r: 50
    signal remove(int index)
    readonly property color tone: item.here ? pal.own : pal.accent
    width: r * 2.3
    height: r * 2.8

    Canvas {
        width: w.width
        height: w.r * 2.3
        property var watched: [w.pal, w.item, w.r]
        onWatchedChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const P = w.pal, R = w.r, cx = width / 2, cy = R * 1.12, t = w.tone, rad = Math.PI / 180, full = 2 * Math.PI;
            const round = (x, y, r, colour) => { c.beginPath(); c.arc(x, y, r, 0, full); c.fillStyle = colour; c.fill(); };
            // A line at an angle, 12 o'clock is up, from one distance to another.
            const ray = (x, y, deg, from, to, width, colour) => {
                const s = Math.sin(deg * rad), k = Math.cos(deg * rad);
                c.beginPath(); c.moveTo(x + from * s, y - from * k); c.lineTo(x + to * s, y - to * k);
                c.lineWidth = width; c.strokeStyle = colour; c.stroke();
            };
            for (let k = P.glow ? 7 : 0; k > 0; k--)
                round(cx, cy, R + k * R * 0.017, Qt.alpha(t, w.item.here ? 0.045 : 0.03));
            round(cx, cy, R, P.face);
            c.lineWidth = Math.max(1.5, R * 0.035);
            c.strokeStyle = w.item.here ? t : Qt.alpha(P.accent, P.glow ? 0.9 : 0.6);
            c.stroke();
            const sy = cy + R * 0.42, sr = R * 0.24, dl = w.item.daylight, turn = min => (min / 60 - 12) / 24 * 360;
            round(cx, sy, sr, Qt.rgba(0, 0, 0, 0.25));
            if (dl && dl.to > dl.from) {
                c.beginPath(); c.moveTo(cx, sy);
                c.arc(cx, sy, sr, (turn(dl.from) - 90) * rad, (turn(dl.to) - 90) * rad, false);
                c.closePath(); c.fillStyle = Qt.alpha(t, 0.45); c.fill();
            }
            ray(cx, sy, turn(w.item.min), 0, sr, Math.max(1, R * 0.02), Qt.alpha(P.ink, 0.9));
            c.lineCap = "round";
            for (let i = 0; i < 12; i++) {
                const big = i % 3 === 0;
                ray(cx, cy, i * 30, R * (big ? 0.80 : 0.85), R * 0.93, R * (big ? 0.035 : 0.022), Qt.alpha(P.ink, big ? 0.85 : 0.5));
            }
            ray(cx, cy, w.item.min / 2, 0, R * 0.5, R * 0.06, w.item.here ? t : P.ink);
            ray(cx, cy, w.item.min % 60 * 6, 0, R * 0.8, R * 0.035, t);
            round(cx, cy, R * 0.05, t);
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: w.r * 0.66
        text: w.item.time
        color: w.pal.ink
        opacity: 0.75
        font.pixelSize: Math.max(8, w.r * 0.17)
    }
    Column {
        y: w.r * 2.24
        width: w.width
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: w.item.name
            color: w.item.here ? w.pal.own : w.pal.ink
            font.pixelSize: Math.max(9, w.r * 0.2)
            font.bold: w.item.here
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: w.item.note
            color: w.item.here ? w.pal.own : w.pal.ink
            opacity: w.item.here ? 1 : 0.6
            font.pixelSize: Math.max(8, w.r * 0.15)
        }
    }
    RoundButton {
        visible: w.editing
        width: Math.max(18, w.r * 0.32)
        height: width
        x: w.width / 2 + w.r * 0.75 - width / 2
        y: w.r * 0.37 - height / 2
        on: true
        icon: "cross"
        colour: Theme.warning
        onClicked: w.remove(w.item.index)
    }
}
