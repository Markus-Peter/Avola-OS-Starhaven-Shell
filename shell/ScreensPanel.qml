// The Screens menu: where the screens stand, then shape, size and scaling of the chosen one.
import QtQuick

Popup {
    id: panel
    centred: true
    cardWidth: 620
    cardHeight: rows.implicitHeight + 28
    // The upper edge stays put when another screen has more choices.
    fullHeight: Math.max(cardHeight, Screens.monitors.length > 1 ? Math.min(700, height - 60) : 0)

    property string screenName: ""
    property string shape: ""
    readonly property var monitor: Screens.monitors.find(m => m.name === screenName)
        ?? Screens.monitors.find(m => m.focused) ?? Screens.monitors[0]
    readonly property var modes: Screens.modesOf(monitor)
    readonly property var shapes: ["16:9", "16:10", "21:9", "32:9"]
    property string typed: ""           // a shape of your own, such as "4:3"
    readonly property string now: {
        if (!monitor)
            return "16:9";
        const name = Screens.shapeOf(monitor.width, monitor.height);
        if (name !== "Other")
            return name;
        const common = ["4:3", "5:4", "3:2"].find(s => Math.abs(Screens.ratioOf(s) - monitor.width / monitor.height) < 0.03);
        return common ?? monitor.width + ":" + monitor.height;
    }
    readonly property string shownShape: shape !== "" ? shape : now
    readonly property var sizes: Screens.sizesFor(monitor, shownShape)
    property bool asking: false
    function take() {
        const w = Number(wide.text.trim().replace(",", ".")), h = Number(high.text.trim().replace(",", "."));
        const good = w > 0 && h > 0 && w / h >= 0.3 && w / h <= 5;
        wrong.visible = !good;
        if (!good)
            return;
        const s = w + ":" + h;
        typed = shapes.includes(s) ? "" : s;
        shape = s;
        asking = false;
    }
    function ratesFor(w, h) {
        return [...new Set(modes.filter(m => m.w === w && m.h === h).map(m => m.rate.toFixed(2)))]
            .sort((a, b) => b - a);
    }
    function pick(w, h, rate, scale, own) {
        const scales = Screens.scalesFor(w, h);
        const wanted = scale ?? monitor.scale;
        const nearest = scales.reduce((a, b) => Math.abs(b - wanted) < Math.abs(a - wanted) ? b : a, 1);
        Screens.change(monitor, { w: w, h: h, rate: rate ?? ratesFor(w, h)[0] ?? "60.00", scale: nearest, own: own ?? !modes.some(m => m.w === w && m.h === h) });
    }

    Component.onCompleted: Screens.refresh()

    Column {
        id: rows
        width: parent.width
        spacing: 12

        Text { text: L.t("Screen settings"); color: Theme.text; font.pixelSize: 16; font.bold: true }
        ScreensPicture {
            visible: Screens.monitors.length > 1
            width: parent.width
            selected: panel.monitor?.name ?? ""
            onChosen: name => { panel.screenName = name; panel.shape = ""; }
        }
        Text {
            text: panel.monitor ? (Screens.monitors.length > 1 ? Screens.numberOf(panel.monitor.name) + "  " + Screens.labelOf(panel.monitor) + ": " : L.t("Now") + ": ") + L.t("%1 at %2 %", Screens.nameOf(panel.monitor.width, panel.monitor.height), Math.round(panel.monitor.scale * 100)) : L.t("No screen found")
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 12
        }
        Text { text: L.t("1. Shape"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.shapes.concat(panel.typed !== "" ? [panel.typed] : panel.shapes.includes(panel.now) ? [] : [panel.now])
                .map(s => [s, s, panel.shownShape === s]).concat([["", L.t("Other\u2026"), false]])
            onChosen: v => {
                if (v !== "") {
                    panel.shape = v;
                    return;
                }
                wrong.visible = false;
                panel.asking = true;
                wide.grab();
            }
        }
        Text { text: L.t("2. Size"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.sizes.map(m => [m, Screens.nameOf(m.w, m.h) + (m.own ? " *" : ""), panel.monitor?.width === m.w && panel.monitor?.height === m.h])
            onChosen: m => panel.pick(m.w, m.h)
        }
        Text {
            visible: panel.sizes.some(m => m.own) || Screens.refused !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            text: Screens.refused !== "" ? L.t("The screen did not take %1, so the old size is back.", Screens.refused)
                : L.t("* Your screen does not list this size. You can try it: without your OK the old size comes back after 15 seconds.")
            color: Screens.refused !== "" ? Theme.warning : Theme.text
            opacity: Screens.refused !== "" ? 1 : 0.6
            font.pixelSize: 11
        }
        Text { text: L.t("3. Scaling (how big everything looks)"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Chips {
            width: parent.width
            options: panel.monitor ? Screens.scalesFor(panel.monitor.width, panel.monitor.height)
                .map(s => [s, Math.round(s * 100) + " %", Math.abs(panel.monitor.scale - s) < 0.01]) : []
            onChosen: s => panel.pick(panel.monitor.width, panel.monitor.height, panel.monitor.refreshRate.toFixed(2), s)
        }
        Text {
            visible: rateChips.options.length > 1
            text: L.t("Refresh rate")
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

    // A shape of your own.
    Rectangle {
        visible: panel.asking
        anchors.fill: parent
        anchors.margins: -14
        radius: Theme.corner(32)
        color: Qt.alpha(Theme.desktop, 0.7)
        MouseArea { anchors.fill: parent; onClicked: panel.asking = false }
        Rectangle {
            anchors.centerIn: parent
            width: 330
            height: ask.implicitHeight + 32
            radius: Theme.corner(32)
            color: Theme.solidCard
            border.width: 1
            border.color: Theme.accent
            MouseArea { anchors.fill: parent }
            Column {
                id: ask
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 12
                Text { text: L.t("Shape of your screen"); color: Theme.text; font.pixelSize: 14; font.bold: true }
                Row {
                    spacing: 8
                    Field { id: wide; width: 64; hint: "4"; onAccepted: high.grab() }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: ":"; color: Theme.text; font.pixelSize: 16; font.bold: true }
                    Field { id: high; width: 64; hint: "3"; onAccepted: panel.take() }
                }
                Text {
                    id: wrong
                    visible: false
                    text: L.t("Two numbers, please, such as 4 and 3")
                    color: Theme.warning
                    font.pixelSize: 11
                }
                Row {
                    spacing: 8
                    PushButton { strong: true; text: L.t("Show sizes"); onClicked: panel.take() }
                    PushButton { text: L.t("Cancel"); onClicked: panel.asking = false }
                }
            }
        }
    }
}
