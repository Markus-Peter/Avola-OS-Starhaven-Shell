// The Screens menu: screen shape, then size, then scaling.
import QtQuick

Popup {
    id: panel
    centred: true
    cardWidth: 620
    cardHeight: rows.implicitHeight + 28

    property string screenName: ""
    property string shape: ""
    readonly property var monitor: Screens.monitors.find(m => m.name === screenName)
        ?? Screens.monitors.find(m => m.focused) ?? Screens.monitors[0]
    readonly property var modes: Screens.modesOf(monitor)
    readonly property string now: monitor ? Screens.shapeOf(monitor.width, monitor.height) : ""
    readonly property string shownShape: shape !== "" ? shape : now
    readonly property var shapes: ["16:9", "16:10", "21:9", "32:9", "Other"]
        .filter(s => modes.some(m => Screens.shapeOf(m.w, m.h) === s))
    // One line per size of this shape, biggest first.
    readonly property var sizes: {
        const seen = ({});
        for (const m of modes)
            if (Screens.shapeOf(m.w, m.h) === shownShape)
                seen[m.w + "x" + m.h] = m;
        return Object.values(seen).sort((a, b) => b.w * b.h - a.w * a.h).slice(0, 8);
    }
    function ratesFor(w, h) {
        return [...new Set(modes.filter(m => m.w === w && m.h === h).map(m => m.rate.toFixed(2)))]
            .sort((a, b) => b - a);
    }
    function pick(w, h, rate, scale) {
        const scales = Screens.scalesFor(w, h);
        const wanted = scale ?? monitor.scale;
        const nearest = scales.reduce((a, b) => Math.abs(b - wanted) < Math.abs(a - wanted) ? b : a, 1);
        Screens.change(monitor, { w: w, h: h, rate: rate ?? ratesFor(w, h)[0], scale: nearest });
    }

    Component.onCompleted: Screens.refresh()

    Column {
        id: rows
        width: parent.width
        spacing: 12

        Text { text: "Screens"; color: Theme.text; font.pixelSize: 16; font.bold: true }
        Chips {
            visible: Screens.monitors.length > 1
            width: parent.width
            options: Screens.monitors.map(m => [m.name, m.name, panel.monitor?.name === m.name])
            onChosen: v => { panel.screenName = v; panel.shape = ""; }
        }
        Text {
            text: panel.monitor ? "Now: " + Screens.nameOf(panel.monitor.width, panel.monitor.height) + " at "
                + Math.round(panel.monitor.scale * 100) + " %" : "No screen found"
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 12
        }
        Text { text: "1. Shape"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.shapes.map(s => [s, s, panel.shownShape === s])
            onChosen: v => panel.shape = v
        }
        Text { text: "2. Size"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.sizes.map(m => [m, Screens.nameOf(m.w, m.h), panel.monitor?.width === m.w && panel.monitor?.height === m.h])
            onChosen: m => panel.pick(m.w, m.h)
        }
        Text { text: "3. Scaling (how big everything looks)"; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.monitor ? Screens.scalesFor(panel.monitor.width, panel.monitor.height)
                .map(s => [s, Math.round(s * 100) + " %", Math.abs(panel.monitor.scale - s) < 0.01]) : []
            onChosen: s => panel.pick(panel.monitor.width, panel.monitor.height, panel.monitor.refreshRate.toFixed(2), s)
        }
        Text {
            visible: rateChips.options.length > 1
            text: "Refresh rate"
            color: Theme.text
            font.pixelSize: 13
            font.bold: true
        }
        Chips {
            id: rateChips
            visible: options.length > 1
            width: parent.width
            options: panel.monitor ? panel.ratesFor(panel.monitor.width, panel.monitor.height)
                .map(r => [r, Math.round(r) + " Hz", Math.abs(panel.monitor.refreshRate - r) < 0.5]) : []
            onChosen: r => panel.pick(panel.monitor.width, panel.monitor.height, r)
        }
    }
}
