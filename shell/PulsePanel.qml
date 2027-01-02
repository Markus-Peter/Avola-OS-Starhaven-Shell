// PULSE, Peek Under the Lovely System Engine: a card for each part of the computer.
// The processor always has the whole width; a last row that is not full shares it.
import QtQuick

Popup {
    id: panel
    name: "pulse"
    applet: "meters"
    side: ["p1", "p2"].includes(layout.at.meters) ? "left" : "right"
    cardWidth: Math.min(640, screen.width - 40)
    cardHeight: Math.min(head.height + 12 + cards.height + 28, screen.height - 2 * away)

    Component.onCompleted: Meters.viewers++
    Component.onDestruction: Meters.viewers--

    readonly property var now: Meters.now
    readonly property var battery: now.battery ?? null
    // The names of the small cards in their order, and which of them are wide.
    readonly property var small: ["mem", "disk", "net"].concat(gpuNames, battery ? ["battery"] : [])
    readonly property var gpuNames: Array.from({ length: Meters.gpus.length }, (x, i) => "gpu" + i)
    readonly property real half: (cards.width - cards.spacing) / 2
    function widthOf(name) {
        const rest = small.filter(n => n !== Settings.pulseDetail);
        const i = rest.indexOf(name);
        // Alone in its row: the last of an odd number, or the one before an opened card.
        if (i < 0)
            return cards.width;
        const at = small.indexOf(Settings.pulseDetail);
        const before = at < 0 ? rest.length : at;
        const place = i < before ? i : i - before;
        const count = i < before ? before : rest.length - before;
        return count % 2 === 1 && place === count - 1 ? cards.width : half;
    }
    function percent(v) { return Math.round(v ?? 0) + " %"; }
    function rowsOf(list, show, whole) { return (list ?? []).map(p => [p[0], show(p[1]), whole > 0 ? p[1] / whole : -1]); }
    function first(list, show) { return list?.length > 0 ? list[0][0] + "  " + show(list[0][1]) : ""; }
    readonly property var share: v => v.toFixed(1) + " %"
    readonly property var speed: v => Meters.size(v) + "/s"

    Item {
        id: head
        width: parent.width
        height: 52
        PulseMark { id: mark; width: 50; height: 50; anchors.verticalCenter: parent.verticalCenter }
        Text {
            id: title
            anchors { left: mark.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: "PULSE"
            color: Theme.accent
            font.pixelSize: 28
            font.bold: true
            font.letterSpacing: 4
        }
        Text {
            anchors { left: title.right; leftMargin: 14; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            readonly property string tone: "" + Theme.accent
            text: ["Peek", "Under", "the", "Lovely", "System", "Engine"].map(w => w === "the" ? w
                : "<font color='" + tone + "'><b>" + w[0] + "</b></font>" + w.slice(1)).join(" ")
            textFormat: Text.StyledText
            color: Theme.text
            font.pixelSize: 13
            elide: Text.ElideRight
        }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8
            RoundButton { icon: "sliders"; onClicked: panel.shell.toggle("settings", panel.screen) }
            PinButton { shell: panel.shell; card: "pulse" }
        }
    }

    // An opened card comes into view.
    readonly property string opened: Settings.pulseDetail
    onOpenedChanged: show.restart()
    Timer {
        id: show
        interval: 60
        running: true
        onTriggered: {
            const card = cards.children.find(c => c.name === panel.opened);
            if (card)
                page.contentY = Math.max(0, Math.min(card.y, page.contentHeight - page.height));
        }
    }

    Flickable {
        id: page
        anchors { top: head.bottom; topMargin: 12; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: cards.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Flow {
            id: cards
            width: parent.width
            spacing: 8

            PulseCard {
                name: "cpu"
                width: cards.width
                title: "CPU"
                device: panel.now.cpuName ?? ""
                values: [panel.percent(panel.now.cpu)].concat(panel.now.mhz ? [Meters.clock(panel.now.mhz)] : [],
                    Meters.temperature > 0 ? [Meters.temperature + " \u00b0C"] : [])
                series: [Meters.past.cpu]
                limit: 100
                note: panel.first(panel.now.topCpu, panel.share)
                PulseList {
                    title: L.t("%1 cores", (panel.now.cores ?? []).length)
                    rows: (panel.now.cores ?? []).map((v, i) => [String(i + 1) + (panel.now.clocks?.[i] ? "   " + Meters.clock(panel.now.clocks[i]) : ""),
                        panel.percent(v), v / 100])
                }
                PulseList { title: L.t("Busiest programs"); rows: panel.rowsOf(panel.now.topCpu, panel.share, 100) }
            }
            PulseCard {
                name: "mem"
                width: panel.widthOf(name)
                title: L.t("Memory")
                device: Meters.size(panel.now.memTotal ?? 0)
                values: [panel.percent(panel.now.mem), L.t("%1 used", Meters.size(panel.now.memUsed ?? 0))]
                    .concat(panel.now.swapTotal ? [L.t("Swap") + " " + panel.percent(100 * panel.now.swapUsed / panel.now.swapTotal)] : [])
                series: [Meters.past.mem]
                limit: 100
                note: panel.first(panel.now.topMem, Meters.size)
                PulseList {
                    rows: [[L.t("Free for programs"), Meters.size((panel.now.memTotal ?? 0) - (panel.now.memUsed ?? 0)), -1],
                        [L.t("Files kept ready"), Meters.size(panel.now.cached ?? 0), -1]]
                        .concat(panel.now.swapTotal ? [[L.t("Swap"), L.t("%1 of %2", Meters.size(panel.now.swapUsed), Meters.size(panel.now.swapTotal)), -1]] : [])
                }
                PulseList { title: L.t("Programs with the most memory"); rows: panel.rowsOf(panel.now.topMem, Meters.size, panel.now.memTotal ?? 0) }
            }
            PulseCard {
                name: "disk"
                width: panel.widthOf(name)
                title: L.t("Disk")
                device: (panel.now.disk ?? "") + (panel.now.diskSize ? " \u00b7 " + Meters.size(panel.now.diskSize) : "")
                values: ["\u2193 " + panel.speed(panel.now.read ?? 0), "\u2191 " + panel.speed(panel.now.write ?? 0)]
                    .concat(panel.now.diskTotal ? [L.t("%1 full", panel.percent(100 * (1 - panel.now.diskFree / panel.now.diskTotal)))] : [])
                series: [Meters.past.read, Meters.past.write]
                note: L.t("read \u00b7 write")
                PulseList { rows: [[L.t("Free"), Meters.size(panel.now.diskFree ?? 0), -1], [L.t("Size"), Meters.size(panel.now.diskTotal ?? 0), -1]] }
                PulseList { title: L.t("Your programs using the disk now"); rows: panel.rowsOf(panel.now.topDisk, panel.speed, 0) }
            }
            PulseCard {
                name: "net"
                width: panel.widthOf(name)
                title: L.t("Network")
                device: panel.now.net ?? ""
                values: ["\u2193 " + panel.speed(panel.now.down ?? 0), "\u2191 " + panel.speed(panel.now.up ?? 0)]
                series: [Meters.past.down, Meters.past.up]
                note: panel.now.address ?? L.t("not connected")
                PulseList {
                    rows: [[L.t("This computer"), panel.now.address ?? "\u2013", -1], [L.t("Router"), panel.now.router ?? "\u2013", -1],
                        [L.t("Received since the start"), Meters.size(panel.now.received ?? 0), -1], [L.t("Sent since the start"), Meters.size(panel.now.sent ?? 0), -1]]
                }
            }
            Repeater {
                model: panel.gpuNames.length
                PulseCard {
                    required property int index
                    readonly property var g: Meters.gpus[index] ?? ({})
                    name: "gpu" + index
                    width: panel.widthOf(name)
                    title: panel.gpuNames.length > 1 ? "GPU " + (index + 1) : "GPU"
                    device: g.name ?? ""
                    values: g.asleep ? ["asleep"] : [panel.percent(g.usage)].concat(g.mhz ? [Meters.clock(g.mhz)] : [],
                        g.power ? [g.power.toFixed(1) + " W"] : [], g.temp ? [Math.round(g.temp) + " \u00b0C"] : [])
                    series: [Meters.past.gpu[index]]
                    limit: 100
                    note: g.vramTotal ? "VRAM " + Meters.size(g.vram) + " / " + Meters.size(g.vramTotal) : ""
                    PulseList { rows: g.vramTotal ? [[L.t("Graphics memory in use"), Meters.size(g.vram), g.vram / g.vramTotal], [L.t("Graphics memory"), Meters.size(g.vramTotal), -1]] : [] }
                }
            }
            PulseCard {
                name: "battery"
                visible: panel.battery !== null
                width: panel.widthOf(name)
                readonly property var b: panel.battery ?? ({ percent: 0, state: "", watts: 0, now: 0, full: 0, design: 0, cycles: 0 })
                readonly property bool draining: b.state === "Discharging"
                readonly property real hours: draining && b.watts > 0 ? b.now / b.watts : 0
                title: L.t("Battery")
                device: b.full > 0 ? Math.round(b.full) + " Wh" : ""
                values: [panel.percent(b.percent)].concat(b.watts > 0 && b.state !== "Full" ? [(draining ? "\u2212" : "+") + b.watts.toFixed(1) + " W"] : [],
                    hours > 0 ? [L.t("%1 left", Math.floor(hours) + " " + L.t("h") + " " + Math.round(hours % 1 * 60) + " " + L.t("min"))] : [])
                note: ({ Discharging: L.t("on battery"), Charging: L.t("charging"), Full: L.t("full") })[b.state] ?? b.state
                PulseList {
                    rows: (panel.battery?.design > 0 ? [[L.t("Health"), panel.percent(100 * panel.battery.full / panel.battery.design), panel.battery.full / panel.battery.design]] : [])
                        .concat(panel.battery?.cycles > 0 ? [[L.t("Charged so far"), L.t("%1 times", panel.battery.cycles), -1]] : [])
                }
            }
        }
    }
}
