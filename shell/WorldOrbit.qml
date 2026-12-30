// V1: a dial of 24 hours, noon at the top, your daylight as a slice. The places
// float around it, each with a line to its time; they push each other aside.
import QtQuick

Item {
    id: v
    required property var clock
    readonly property var pal: clock.pal
    readonly property real side: Math.min(width, height)
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real dialR: side * 0.25
    readonly property real orbitR: side * 0.385
    readonly property real bubR: side * 0.098
    function angleOf(min) { return (min / 60 - 12) / 24 * 360; }
    function at(deg, r) { const t = deg * Math.PI / 180; return { x: cx + r * Math.sin(t), y: cy - r * Math.cos(t) }; }

    readonly property var placed: {
        const g = clock.groups.map((x, i) => ({ i: i, want: angleOf(x.min), a: angleOf(x.min) }));
        const n = g.length;
        const gap = Math.min(360 / Math.max(1, n), 2 * Math.asin(Math.min(1, (bubR + side * 0.012) / Math.max(1, orbitR))) * 180 / Math.PI);
        g.sort((p, q) => p.want - q.want);
        for (let round = 0; round < 300 && n > 1; round++) {
            for (let k = 0; k < n; k++) {
                const p = g[k], q = g[(k + 1) % n];
                const d = q.a - p.a + (k === n - 1 ? 360 : 0);
                if (d < gap) {
                    p.a -= (gap - d) / 2;
                    q.a += (gap - d) / 2;
                }
            }
            for (const p of g)
                p.a += (p.want - p.a) * 0.02;
        }
        const out = [];
        for (const p of g)
            out[p.i] = p.a;
        return out;
    }

    Canvas {
        anchors.fill: parent
        property var watched: [v.pal, v.placed, v.width, v.height, v.clock.minuteMs, v.clock.hereDaylight]
        onWatchedChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const P = v.pal, R = v.dialR, rad = Math.PI / 180, full = 2 * Math.PI;
            const slice = (from, to, colour) => {
                c.beginPath();
                c.moveTo(v.cx, v.cy);
                c.arc(v.cx, v.cy, R, (v.angleOf(from) - 90) * rad, (v.angleOf(to) - 90) * rad, false);
                c.closePath();
                c.fillStyle = colour;
                c.fill();
            };
            const round = (x, y, r, colour) => { c.beginPath(); c.arc(x, y, r, 0, full); c.fillStyle = colour; c.fill(); };
            const line = (a, b, w, colour) => { c.beginPath(); c.moveTo(a.x, a.y); c.lineTo(b.x, b.y); c.lineWidth = w; c.strokeStyle = colour; c.stroke(); };
            const dl = v.clock.hereDaylight;
            if (dl && P.glow)
                slice(dl.to, dl.from + 1440, P.nightArc);
            if (dl && dl.to > dl.from)
                slice(dl.from, dl.to, P.wedge);
            for (let k = P.glow ? 6 : 0; k > 0; k--) {
                c.beginPath(); c.arc(v.cx, v.cy, R, 0, full);
                c.lineWidth = 2 + k * 3; c.strokeStyle = Qt.alpha(P.accent, 0.035); c.stroke();
            }
            c.beginPath(); c.arc(v.cx, v.cy, R, 0, full);
            c.lineWidth = Math.max(1.5, R * 0.02); c.strokeStyle = P.ring; c.stroke();
            for (let h = 0; h < 24; h++) {
                const big = h % 6 === 0;
                line(v.at(h * 15, R), v.at(h * 15, R * (big ? 0.9 : 0.955)), big ? 2 : 1.2, Qt.alpha(P.ink, big ? 0.55 : 0.25));
            }
            v.clock.groups.forEach((g, i) => {
                if (v.placed[i] === undefined)
                    return;
                const b = v.at(v.placed[i], v.orbitR), d = v.at(v.angleOf(g.min), R), a = Math.atan2(d.y - b.y, d.x - b.x);
                line({ x: b.x + v.bubR * Math.cos(a), y: b.y + v.bubR * Math.sin(a) }, d, 1.5, g.here ? P.ownLine : P.line);
                const colour = g.here ? P.own : P.dot, r = g.here ? 4.5 : 3.6;
                for (let k = P.glow ? 5 : 0; k > 0; k--)
                    round(d.x, d.y, r + k * 2, Qt.alpha(colour, 0.05));
                round(d.x, d.y, r, colour);
            });
            c.lineCap = "round";
            line({ x: v.cx, y: v.cy }, v.at(v.angleOf(v.clock.hereMin), R * 0.78), Math.max(2.5, R * 0.03), P.own);
            round(v.cx, v.cy, Math.max(3.5, R * 0.045), P.own);
        }
    }
    Repeater {
        model: [12, 18, 0, 6]
        Text {
            required property int modelData
            readonly property var p: v.at(v.angleOf(modelData * 60), v.dialR * 0.78)
            x: p.x - width / 2
            y: p.y - height / 2
            text: modelData
            color: v.pal.ink
            opacity: 0.6
            font.pixelSize: 10
        }
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        // On the side of the dial where the hand is not.
        y: v.cy + v.dialR * (Math.abs(v.clock.hereMin - 720) < 360 ? 0.4 : -0.4) - height / 2
        text: v.clock.hhmm(v.clock.hereMin)
        color: v.pal.ink
        font.pixelSize: Math.max(14, v.dialR * 0.26)
        font.bold: true
    }
    Repeater {
        model: v.clock.groups
        WorldBubble {
            required property var modelData
            required property int index
            readonly property var p: v.at(v.placed[index] ?? 0, v.orbitR)
            x: p.x - width / 2
            y: p.y - height / 2
            r: v.bubR
            group: modelData
            pal: v.pal
            editing: v.clock.editing
            onRemove: i => v.clock.remove(i)
        }
    }
}
