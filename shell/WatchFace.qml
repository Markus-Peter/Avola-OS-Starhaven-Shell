// The watch in the background picture, drawn live in the accent colour.
// The same look as on KDE: hands start at the centre, with no tail behind it.
import QtQuick

Canvas {
    id: face
    property real radius: 100
    property real k: 1
    property string style: "hands"      // hands | comets | orbits | stars
    property bool stars: true
    property bool seconds: false
    property color accent: "#E5383B"
    property bool dark: true
    property date now: new Date()
    readonly property color white: dark ? "#FFFFFF" : "#28282D"

    width: 2 * (1.08 * radius + 30 * k)
    height: width
    renderStrategy: Canvas.Cooperative

    Timer {
        interval: face.seconds ? 1000 : Math.max(1000, (60 - new Date().getSeconds()) * 1000)
        running: face.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: { face.now = new Date(); face.requestPaint(); }
    }
    onStyleChanged: requestPaint()
    onStarsChanged: requestPaint()
    onSecondsChanged: requestPaint()
    onAccentChanged: requestPaint()
    onDarkChanged: requestPaint()
    onRadiusChanged: requestPaint()

    onPaint: {
        const g = getContext("2d");
        g.reset();
        g.clearRect(0, 0, width, height);
        const cx = width / 2, cy = height / 2, R = face.radius, k = face.k;
        const t = face.now;
        const hourA = ((t.getHours() % 12) + t.getMinutes() / 60) * 30;
        const minA = t.getMinutes() * 6 + (face.seconds ? t.getSeconds() / 10 : 0);
        const acc = face.accent, white = face.white;
        const soft = (c, a) => Qt.rgba(c.r, c.g, c.b, a);
        const pt = (angle, r) => {          // 12 o'clock is up
            const a = (angle - 90) * Math.PI / 180;
            return [cx + Math.cos(a) * r, cy + Math.sin(a) * r];
        };
        const glow = (colour, sigma) => {
            g.shadowColor = sigma ? soft(colour, 0.5) : "transparent";
            g.shadowBlur = sigma * 2;
        };
        const line = (angle, len, w, colour, sigma) => {
            const p = pt(angle, len);
            glow(colour, sigma);
            g.strokeStyle = colour; g.lineWidth = w; g.lineCap = "round";
            g.beginPath(); g.moveTo(cx, cy); g.lineTo(p[0], p[1]); g.stroke();
        };
        const dot = (p, r, colour, sigma) => {
            glow(colour, sigma);
            g.fillStyle = colour;
            g.beginPath(); g.arc(p[0], p[1], r, 0, 2 * Math.PI); g.fill();
        };
        const circle = (r, colour) => {
            glow(colour, 0);
            g.strokeStyle = colour; g.lineWidth = k;
            g.beginPath(); g.arc(cx, cy, r, 0, 2 * Math.PI); g.stroke();
        };

        if (face.stars && face.style !== "stars")
            for (let h = 0; h < 12; h++)
                dot(pt(h * 30, 1.08 * R), (h % 3 === 0 ? 3 : 2) * k, white, 4 * k);

        if (face.style === "hands") {
            line(hourA, 0.55 * R, 4 * k, acc, 10 * k);
            line(minA, 0.85 * R, 2 * k, acc, 10 * k);
            dot([cx, cy], 6 * k, acc, 10 * k);
        } else if (face.style === "comets") {
            line(hourA, 0.55 * R, 2 * k, soft(acc, 0.55), 0);
            dot(pt(hourA, 0.55 * R), 7 * k, acc, 16 * k);
            line(minA, 0.88 * R, k, soft(acc, 0.55), 0);
            dot(pt(minA, 0.88 * R), 5 * k, acc, 12 * k);
        } else if (face.style === "orbits") {
            circle(0.5 * R, soft(acc, 0.35));
            circle(0.9 * R, soft(acc, 0.35));
            dot(pt(hourA, 0.5 * R), 9 * k, acc, 16 * k);
            dot(pt(minA, 0.9 * R), 6 * k, acc, 12 * k);
        } else {
            const current = t.getHours() % 12;
            for (let h = 0; h < 12; h++) {
                if (h === current) dot(pt(h * 30, R), 6 * k, acc, 18 * k);
                else if (face.stars) dot(pt(h * 30, R), 2 * k, white, 4 * k);
            }
            line(minA, 0.8 * R, k, soft(acc, 0.9), 6 * k);
            dot([cx, cy], 4 * k, acc, 8 * k);
        }

        if (face.seconds)
            dot(pt(t.getSeconds() * 6, 1.08 * R), 3 * k, soft(acc, 0.9), 8 * k);
    }
}
