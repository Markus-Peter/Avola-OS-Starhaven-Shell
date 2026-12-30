// V3: a watch with hands for each place, in the grid that makes them biggest.
import QtQuick

Item {
    id: v
    required property var clock
    readonly property int n: Math.max(1, clock.items.length)
    function radius(c) { return Math.min(width / c / 2.3, height / Math.ceil(n / c) / 2.85); }
    // A full grid wins when its watches are at most 15 % smaller: eight are 4 x 2.
    readonly property int cols: {
        const gaps = c => Math.ceil(n / c) * c - n;
        let best = 1;
        for (let c = 2; c <= n; c++)
            if (radius(c) > radius(best) + 0.5)
                best = c;
        let pick = best;
        for (let c = 1; c <= n; c++)
            if (gaps(c) < gaps(pick) && radius(c) >= radius(best) * 0.85)
                pick = c;
        return pick;
    }
    readonly property int rows: Math.ceil(n / cols)
    readonly property real r: Math.max(16, radius(cols))
    readonly property real cellW: width / cols
    readonly property real cellH: Math.min(height / rows, r * 2.95)

    Repeater {
        model: v.clock.items
        WorldWatch {
            required property var modelData
            required property int index
            readonly property int line: Math.floor(index / v.cols)
            // A last row that is not full stands in the middle.
            readonly property int inRow: line === v.rows - 1 ? v.n - line * v.cols : v.cols
            x: (v.width - inRow * v.cellW) / 2 + (index % v.cols) * v.cellW + (v.cellW - width) / 2
            y: (v.height - v.cellH * v.rows) / 2 + line * v.cellH + (v.cellH - height) / 2
            r: v.r
            item: modelData
            pal: v.clock.pal
            editing: v.clock.editing
            onRemove: i => v.clock.remove(i)
        }
    }
}
