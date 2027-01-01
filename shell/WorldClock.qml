// The time in up to eight cities, in three pictures (V1 orbit, V2 map, V3 watches)
// and two styles (Soft, Glow). Places with the same time share a bubble.
// Everything is drawn again once a minute, and only while the card is open.
import QtQuick
import "cities.js" as Cities
import "sun.js" as Sun

Item {
    id: wc
    required property date now
    readonly property int most: 8
    property bool adding: false
    property bool editing: false

    readonly property var places: Settings.worldClocks.map(e => {
        const p = e.split("|");
        return { name: p[0], country: p[1], lat: Number(p[2]), lon: Number(p[3]), zone: p[4] };
    })

    // The system knows every city's summer time; ask again at each quarter of an hour.
    readonly property var offsets: Zones.offsets
    readonly property string localZone: Zones.here
    readonly property int hereOffset: offsets[""] ?? -now.getTimezoneOffset()
    readonly property var wanted: places.map(p => p.zone).concat(found.map(c => c.split("|")[4]))
    readonly property int quarter: Math.floor(now.getTime() / 900000)
    onWantedChanged: again.restart()
    onQuarterChanged: again.restart()
    Timer {
        id: again
        running: true
        interval: 60
        onTriggered: Zones.ask(wc.wanted)
    }

    readonly property real minuteMs: Math.floor(now.getTime() / 60000) * 60000
    readonly property var minute: new Date(minuteMs)
    readonly property int hereMin: ((minute.getUTCHours() * 60 + minute.getUTCMinutes() + hereOffset) % 1440 + 1440) % 1440
    function hhmm(m) { return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0"); }
    function difference(off) {
        const d = (off - hereOffset) / 60;
        const a = Math.abs(d);
        return d === 0 ? "" : (d > 0 ? "+" : "\u2212") + (Number.isInteger(a) ? a : Number(a.toFixed(2))) + " h";
    }

    // One entry for each place, ready to draw: your own first, then by time.
    readonly property var items: {
        const out = [], utc = minute.getUTCHours() * 60 + minute.getUTCMinutes();
        const dayOf = off => Math.floor((minuteMs + off * 60000) / 86400000);
        const own = places.some(p => p.zone === localZone);
        places.forEach((p, i) => {
            const off = offsets[p.zone];
            if (off === undefined)
                return;
            const min = ((utc + off) % 1440 + 1440) % 1440;
            const days = dayOf(off) - dayOf(hereOffset);
            const here = own ? p.zone === localZone : off === hereOffset;
            const note = here ? L.t("here") : difference(off) === "" ? L.t("same time")
                : difference(off) + (days > 0 ? " \u00b7 " + L.t("tmrw") : days < 0 ? " \u00b7 " + L.t("yday") : "");
            out.push({ index: i, name: p.name, lat: p.lat, lon: p.lon, off: off, min: min, time: hhmm(min), here: here,
                note: note, daylight: Sun.daylight(p.lat, p.lon, minute, off) });
        });
        return out.sort((a, b) => (b.here - a.here) || (a.off - b.off));
    }
    // While places are removed, each has a bubble of its own.
    readonly property var groups: {
        const alone = it => ({ min: it.min, time: it.time, here: it.here, note: it.note, members: [it] });
        if (editing)
            return items.map(alone);
        const by = {}, order = [];
        for (const it of items) {
            if (by[it.off]) {
                by[it.off].members.push(it);
            } else {
                by[it.off] = alone(it);
                order.push(by[it.off]);
            }
        }
        return order;
    }
    readonly property var hereDaylight: {
        const own = items.find(it => it.here);
        if (own)
            return own.daylight;
        const c = Cities.CITIES.find(x => x.split("|")[4] === localZone)?.split("|");
        return c ? Sun.daylight(Number(c[2]), Number(c[3]), minute, hereOffset) : null;
    }

    readonly property var pal: {
        const a = Theme.accent, ink = Theme.text, glow = Settings.worldStyle === "glow";
        const hue = a.hslHue < 0 ? 0.55 : a.hslHue;
        // Glow has a partner a sixth of the colour circle away.
        const own = glow ? Theme.fit(Qt.hsla((hue + (hue > 0.15 && hue < 0.45 ? 5 / 6 : 1 / 6)) % 1, 0.7, 0.7, 1), Theme.window, 3)
            : Theme.partnerColor;
        const tint = share => Theme.mix(Theme.solidCard, glow ? own : a, share);
        return {
            glow: glow, accent: a, ink: ink, own: own, dot: a,
            land: Qt.alpha(a, glow ? 0.10 : 0.20), coast: Qt.alpha(a, glow ? 0.75 : 0.55), sea: Qt.alpha(glow ? own : a, glow ? 0.05 : 0.06),
            night: glow ? 0.55 : 0.5,
            ring: Qt.alpha(a, glow ? 0.8 : 0.6), wedge: Qt.alpha(a, glow ? 0.25 : 0.32), nightArc: Qt.alpha(own, glow ? 0.10 : 0),
            bubble: tint(glow ? 0.08 : 0.14), face: tint(glow ? 0.05 : 0.14),
            bubbleRing: Qt.alpha(a, glow ? 0.7 : 0.55), line: Qt.alpha(a, glow ? 0.65 : 0.6), ownLine: Qt.alpha(own, 0.9)
        };
    }

    function add(city) {
        const p = city.split("|");
        if (places.length < most && !places.some(x => x.name === p[0] && x.zone === p[4]))
            Settings.worldClocks = Settings.worldClocks.concat([city]);
        adding = false;
    }
    function remove(i) {
        Settings.worldClocks = Settings.worldClocks.filter((e, n) => n !== i);
        if (places.length === 0)
            editing = false;
    }
    onAddingChanged: {
        search.text = "";
        if (adding)
            search.grab();
    }
    readonly property var found: {
        const q = search.text.trim().toLowerCase(), first = [], more = [];
        if (!adding || q.length < 2)
            return [];
        for (const c of Cities.CITIES) {
            const [name, country] = c.toLowerCase().split("|");
            if (name.startsWith(q))
                first.push(c);
            else if (more.length < 6 && (name.includes(q) || country.startsWith(q)))
                more.push(c);
            if (first.length === 6)
                break;
        }
        return first.concat(more).slice(0, 6);
    }

    Row {
        id: head
        anchors.right: parent.right
        // Beside the pin's column there is room; nothing moves when the first place comes.
        height: 26
        spacing: 6
        Segments { model: ["V1", "V2", "V3"]; current: Settings.worldView - 1; onPicked: i => Settings.worldView = i + 1 }
        Segments {
            model: [L.t("Soft"), L.t("Glow")]
            current: Settings.worldStyle === "glow" ? 1 : 0
            onPicked: i => Settings.worldStyle = i === 1 ? "glow" : "soft"
        }
        RoundButton { icon: "plus"; on: wc.adding; usable: wc.places.length < wc.most; onClicked: { wc.editing = false; wc.adding = !wc.adding; } }
        RoundButton { icon: "pencil"; on: wc.editing; usable: wc.places.length > 0; onClicked: { wc.adding = false; wc.editing = !wc.editing; } }
    }
    Column {
        id: finder
        anchors.top: head.bottom
        anchors.topMargin: 8
        width: parent.width
        visible: wc.adding
        spacing: 2
        Field {
            id: search
            width: parent.width
            hint: L.t("City, for example Chiang Mai")
            onAccepted: if (wc.found.length > 0) wc.add(wc.found[0])
            Keys.onEscapePressed: wc.adding = false
        }
        Repeater {
            model: wc.found
            Line {
                required property string modelData
                readonly property var p: modelData.split("|")
                readonly property var off: wc.offsets[p[4]]
                height: 24
                label: p[0]
                detail: p[1] + (off === undefined ? "" : "  \u00b7  " + (wc.difference(off) || L.t("same time")))
                onClicked: wc.add(modelData)
            }
        }
    }
    Text {
        anchors.centerIn: parent
        visible: wc.places.length === 0 && !wc.adding
        text: L.t("No places yet \u2013 add one with +.")
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 12
    }
    Loader {
        anchors { top: wc.adding ? finder.bottom : head.bottom; topMargin: 8; left: parent.left; right: parent.right; bottom: parent.bottom }
        active: wc.items.length > 0
        // Long results leave no room for a picture.
        visible: height > 120
        sourceComponent: Settings.worldView === 2 ? map : Settings.worldView === 3 ? watches : orbit
    }
    Component { id: orbit; WorldOrbit { clock: wc } }
    Component { id: map; WorldMap { clock: wc } }
    Component { id: watches; WorldWatches { clock: wc } }
}
