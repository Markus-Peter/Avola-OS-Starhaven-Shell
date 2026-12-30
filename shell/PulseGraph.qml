// The last two minutes on a faint grid: one or two lines, filled below.
import QtQuick

Canvas {
    id: graph
    property var series: []
    property real limit: 0                // the end of the scale, 0 fits it to the values
    readonly property var colours: [Theme.accent, Theme.text]
    property var watched: [Meters.tick, width, height, colours]
    onWatchedChanged: requestPaint()

    onPaint: {
        const c = getContext("2d"), w = width, h = height;
        c.reset();
        c.lineWidth = 1;
        c.strokeStyle = Qt.alpha(Theme.text, 0.08);
        const line = (x1, y1, x2, y2) => { c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2); c.stroke(); };
        for (let i = 1; i < 4; i++)
            line(0, Math.round(h * i / 4) + 0.5, w, Math.round(h * i / 4) + 0.5);
        for (let i = 1; i < 6; i++)
            line(Math.round(w * i / 6) + 0.5, 0, Math.round(w * i / 6) + 0.5, h);
        let end = limit;
        if (end <= 0) {
            end = 1024;
            for (const s of series)
                for (const v of s)
                    end = Math.max(end, v * 1.15);
        }
        series.forEach((s, k) => {
            if (s.length < 2)
                return;
            const step = w / (Meters.kept - 1), first = w - (s.length - 1) * step;
            const y = v => h - Math.min(1, v / end) * (h - 2);
            const trace = () => s.forEach((v, i) => c.lineTo(first + i * step, y(v)));
            c.beginPath();
            c.moveTo(first, h);
            trace();
            c.lineTo(w, h);
            c.closePath();
            c.fillStyle = Qt.alpha(colours[k], 0.22);
            c.fill();
            c.beginPath();
            c.moveTo(first, y(s[0]));
            trace();
            c.lineWidth = 1.5;
            c.strokeStyle = colours[k];
            c.stroke();
        });
    }
}
