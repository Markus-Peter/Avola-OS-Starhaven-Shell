// V2: the world with the night where it is now, and a small sun where it stands
// overhead. Bubbles above and below the map, each with a line to its city.
// Land: Natural Earth 1:110m (public domain).
import QtQuick
import QtQuick.Shapes
import "sun.js" as Sun
import "world.js" as World

Item {
    id: v
    required property var clock
    readonly property var pal: clock.pal
    readonly property var sun: Sun.subsolar(clock.minute)
    readonly property real gap: Math.max(4, width * 0.012)
    readonly property real bubR: Math.max(18, Math.min(width / 13, height * 0.12))
    readonly property real mapH: Math.max(40, Math.min((width - 2 * gap) / 2, height - 4 * bubR - 4 * gap))
    readonly property real mapW: mapH * 2
    readonly property real mapX: (width - mapW) / 2
    readonly property real mapY: (height - mapH) / 2
    function pos(lat, lon) { return { x: mapX + (lon + 180) / 360 * mapW, y: mapY + (90 - lat) / 180 * mapH }; }

    // From 15 degrees north on above the map, the others below; a full row gives some away.
    readonly property var placed: {
        const mean = list => list.reduce((s, x) => s + x, 0) / list.length;
        const all = clock.groups.map((g, i) => ({ i: i, x: 0, want: mean(g.members.map(m => pos(m.lat, m.lon).x)), lat: mean(g.members.map(m => m.lat)) }));
        const fits = Math.max(1, Math.floor((width + gap) / (2 * bubR + gap)));
        const top = all.filter(g => g.lat >= 15).sort((a, b) => a.lat - b.lat);
        const low = all.filter(g => g.lat < 15).sort((a, b) => b.lat - a.lat);
        while (top.length > fits && low.length < fits)
            low.push(top.shift());
        while (low.length > fits && top.length < fits)
            top.push(low.shift());
        const out = [];
        const pack = (row, y) => {
            row.sort((a, b) => a.want - b.want);
            let end = -gap;
            for (const g of row) {
                g.x = Math.max(bubR, g.want, end + gap + bubR);
                end = g.x + bubR;
            }
            let start = width + gap;
            for (let k = row.length - 1; k >= 0; k--) {
                row[k].x = Math.max(bubR, Math.min(row[k].x, start - gap - bubR));
                start = row[k].x - bubR;
            }
            for (const g of row)
                out[g.i] = { x: g.x, y: y };
        };
        pack(top, mapY - gap - bubR);
        pack(low, mapY + mapH + gap + bubR);
        return out;
    }

    Item {
        id: map
        x: v.mapX
        y: v.mapY
        width: v.mapW
        height: v.mapH
        clip: true
        Rectangle { anchors.fill: parent; color: v.pal.sea; radius: 6 }
        Shape {
            width: 360
            height: 180
            transform: Scale { xScale: map.width / 360; yScale: map.height / 180 }
            ShapePath {
                fillColor: v.pal.land
                strokeColor: v.pal.coast
                strokeWidth: 360 / Math.max(1, map.width)
                joinStyle: ShapePath.RoundJoin
                PathSvg { path: World.LAND }
            }
        }
        ShaderEffect {
            anchors.fill: parent
            property color shade: "black"
            property real strength: v.pal.night
            property real subLat: v.sun.lat * Math.PI / 180
            property real subLon: v.sun.lon * Math.PI / 180
            fragmentShader: Qt.resolvedUrl("night.frag.qsb")
        }
        Rectangle { anchors.fill: parent; color: "transparent"; radius: 6; border.width: 1; border.color: Qt.alpha(v.pal.glow ? v.pal.accent : v.pal.ink, 0.25) }
    }
    Canvas {
        anchors.fill: parent
        property var watched: [v.pal, v.placed, v.width, v.height, v.clock.minuteMs]
        onWatchedChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const P = v.pal, full = 2 * Math.PI, s = v.pos(v.sun.lat, v.sun.lon);
            const round = (x, y, r, colour) => { c.beginPath(); c.arc(x, y, r, 0, full); c.fillStyle = colour; c.fill(); };
            const line = (x1, y1, x2, y2, w, colour) => { c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.lineWidth = w; c.strokeStyle = colour; c.stroke(); };
            const light = P.glow ? P.own : P.accent;
            c.beginPath(); c.arc(s.x, s.y, 4.5, 0, full); c.lineWidth = 1.5; c.strokeStyle = light; c.stroke();
            for (let k = 0; k < 8; k++) {
                const x = Math.cos(k * Math.PI / 4), y = Math.sin(k * Math.PI / 4);
                line(s.x + 7.5 * x, s.y + 7.5 * y, s.x + 11 * x, s.y + 11 * y, 1.5, light);
            }
            v.clock.groups.forEach((g, i) => {
                const b = v.placed[i];
                if (!b)
                    return;
                for (const m of g.members) {
                    const d = v.pos(m.lat, m.lon), a = Math.atan2(d.y - b.y, d.x - b.x);
                    line(b.x + v.bubR * Math.cos(a), b.y + v.bubR * Math.sin(a), d.x, d.y, 1.4, g.here ? P.ownLine : P.line);
                    const colour = g.here ? P.own : P.dot, r = g.here ? 4.2 : 3.4;
                    for (let k = P.glow ? 5 : 0; k > 0; k--)
                        round(d.x, d.y, r + k * 2, Qt.alpha(colour, 0.06));
                    round(d.x, d.y, r, colour);
                }
            });
        }
    }
    Repeater {
        model: v.clock.groups
        WorldBubble {
            required property var modelData
            required property int index
            readonly property var p: v.placed[index] ?? { x: -999, y: -999 }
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
