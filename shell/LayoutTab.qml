// The screen picture: click a bar or panel, then say what it holds.
import QtQuick
import Quickshell

Column {
    id: tab
    required property var shell
    signal say(string text)

    property string key: "main"         // which screens are being arranged
    property string selected: "top"
    readonly property var layout: key === "main" ? Settings.main : Settings.other
    readonly property var zone: layout.zones[selected]
    readonly property bool panel: selected.startsWith("p")
    property bool adding: false

    onSelectedChanged: adding = false

    function change(f) { Settings.edit(key, l => f(l.zones[selected])); }
    function appName(id) {
        DesktopEntries.applications.values;
        return DesktopEntries.byId(id)?.name ?? id;
    }

    width: parent.width
    spacing: 10

    Choice {
        title: L.t("Layout")
        note: L.t("Each one keeps its own places and sizes")
        options: [["top", L.t("Top bar + dock"), true], ["bottom", L.t("Bottom panel"), true]]
        value: Settings.arrangement
        onChosen: v => {
            Settings.arrangement = v;
            tab.selected = v === "bottom" ? "dock" : "top";
        }
    }

    Row {
        spacing: 8
        Text { anchors.verticalCenter: parent.verticalCenter; text: L.t("Screen"); color: Theme.text; font.pixelSize: 12; opacity: 0.6 }
        Chips {
            width: 320
            options: [["main", L.t("First screen"), tab.key === "main"], ["other", L.t("Other screens"), tab.key === "other"]]
            onChosen: v => {
                tab.key = v;
            }
        }
    }
    // Here as well as under "Bars": whoever arranges the other screens wants to see something there.
    Choice {
        visible: tab.key === "other"
        title: L.t("Bars and dock on the other screens")
        note: Settings.screens !== "all" ? L.t("Nothing is shown there now")
            : Settings.otherBars === "own" ? L.t("They have their own layout")
            : L.t("They copy the first screen until you change something below")
        options: [["none", L.t("None"), true], ["same", L.t("Same as the first"), true], ["own", L.t("Their own"), true]]
        value: Settings.screens !== "all" ? "none" : Settings.otherBars
        onChosen: v => {
            Settings.screens = v === "none" ? "main" : "all";
            if (v !== "none")
                Settings.otherBars = v;
        }
    }

    Rectangle {
        id: picture
        width: parent.width
        height: 230
        radius: Theme.corner(24)
        color: Theme.desktop
        border.width: 1
        border.color: Theme.line

        readonly property var places: ({
            top: [8, 8, width - 16, 34],
            p1: [8, 52, 92, 76],
            p2: [8, 134, 92, 52],
            p3: [width - 100, 52, 92, 76],
            p4: [width - 100, 134, 92, 52],
            dock: Settings.bottom ? [8, height - 42, width - 16, 34] : [110, height - 42, width - 220, 34]
        })

        Repeater {
            model: ["top", "p1", "p2", "p3", "p4", "dock"]
            Rectangle {
                id: box
                required property string modelData
                readonly property var spot: picture.places[modelData]
                readonly property var zone: tab.layout.zones[modelData]
                readonly property bool on: zone.on && (!modelData.startsWith("p") || Settings.sidePanels)
                readonly property var inside: Settings.applets.filter(a => tab.layout.at[a[0]] === modelData).map(a => a[0] === "menu" ? L.t("Avola") : a[1])
                    .concat(zone.apps.length > 0 ? [L.t("%1 apps", zone.apps.length)] : [])
                readonly property bool attached: Settings.position === "attach"
                x: attached && (modelData === "p1" || modelData === "p2") ? 0
                    : attached && (modelData === "p3" || modelData === "p4") ? spot[0] + 8 : spot[0]
                y: attached && modelData === "top" ? 0 : attached && modelData === "dock" ? spot[1] + 8 : spot[1]
                width: spot[2]
                height: spot[3]
                radius: Theme.corner(24)
                color: on ? Theme.box : "transparent"
                border.width: tab.selected === modelData ? 2 : 1
                border.color: tab.selected === modelData ? Theme.accent : Theme.line
                Text {
                    anchors.fill: parent
                    anchors.margins: 4
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    text: !box.on ? L.t("%1 (off)", box.modelData.startsWith("p") ? L.t(box.zone.name) : Settings.zoneNames[box.modelData])
                        : box.inside.length > 0 ? box.inside.join(" \u00b7 ")
                        : box.modelData.startsWith("p") ? L.t(box.zone.name) : Settings.zoneNames[box.modelData]
                    color: Theme.text
                    opacity: box.on ? 1 : 0.45
                    font.pixelSize: 11
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: tab.selected = box.modelData
                }
            }
        }
    }

    Text {
        text: tab.panel ? L.t(tab.zone.name) : Settings.zoneNames[tab.selected]
        color: Theme.text
        font.pixelSize: 13
        font.bold: true
    }
    Chips {
        width: parent.width
        visible: tab.selected !== (Settings.bottom ? "dock" : "top")
        options: [[true, L.t("Shown"), tab.zone.on], [false, L.t("Off"), !tab.zone.on]]
        onChosen: v => {
            if (!v && tab.layout.at.menu === tab.selected) {
                tab.say(L.t("The Avola menu is in here. Choose another place for it first."));
                return;
            }
            tab.change(z => z.on = v);
            if (v && tab.panel)
                Settings.sidePanels = true;
        }
    }
    Text { text: L.t("Contains"); color: Theme.text; font.pixelSize: 12; opacity: 0.6 }
    Chips {
        width: parent.width
        options: Settings.applets.map(a => [a[0], a[1], tab.layout.at[a[0]] === tab.selected])
        onChosen: v => {
            const before = Settings.place(tab.key, v, tab.selected);
            const name = Settings.applets.find(a => a[0] === v)[1];
            if (before === tab.selected && v === "menu")
                tab.say(L.t("The Avola menu is always somewhere. Choose another place for it."));
            else if (before !== "" && before !== tab.selected)
                tab.say(L.t("%1 moved from %2 to %3.", name, Settings.zoneNames[before], Settings.zoneNames[tab.selected]));
        }
    }
    Text { text: L.t("Hiding"); color: Theme.text; font.pixelSize: 12; opacity: 0.6 }
    Chips {
        width: parent.width
        options: [["always", L.t("Always"), tab.zone.hide === "always"], ["covered", L.t("Hide if covered"), tab.zone.hide === "covered"],
            ["hidden", L.t("Hidden"), tab.zone.hide === "hidden"]]
        onChosen: v => tab.change(z => z.hide = v)
    }
    Slider {
        title: tab.selected === "top" ? L.t("Bar height") : tab.selected === "dock" && !Settings.bottom ? L.t("Dock size") : L.t("Panel size")
        from: 24
        to: tab.selected === "top" ? 64 : 72
        step: 2
        value: tab.zone.size
        shown: value + " px"
        onMoved: v => tab.change(z => z.size = v)
    }

    // Name and apps of a side panel.
    Column {
        visible: tab.panel
        width: parent.width
        spacing: 8
        Row {
            spacing: 8
            Text { anchors.verticalCenter: parent.verticalCenter; text: L.t("Name"); color: Theme.text; font.pixelSize: 12; opacity: 0.6 }
            Field {
                id: nameField
                width: 200
                text: tab.zone.name ?? ""
                hint: L.t("Name, then Enter")
                onAccepted: name => {
                    tab.change(z => z.name = name.trim() || "Panel");
                    tab.say(L.t("Saved."));
                }
            }
        }
        Text { text: L.t("Apps (click one to take it out)"); color: Theme.text; font.pixelSize: 12; opacity: 0.6 }
        Chips {
            width: parent.width
            options: tab.zone.apps.map(id => [id, tab.appName(id) + "  \u00d7", false]).concat([["+", L.t("+ Add"), tab.adding]])
            onChosen: v => {
                if (v === "+")
                    tab.adding = !tab.adding;
                else
                    tab.change(z => z.apps = z.apps.filter(a => a !== v));
            }
        }
        Field {
            id: find
            visible: tab.adding
            width: 280
            hint: L.t("Search apps")
        }
        Chips {
            visible: tab.adding
            width: parent.width
            options: DesktopEntries.applications.values
                .filter(a => !a.noDisplay && !tab.zone.apps.includes(a.id) && a.name.toLowerCase().includes(find.text.trim().toLowerCase()))
                .sort((a, b) => a.name.localeCompare(b.name)).slice(0, 12).map(a => [a.id, a.name, false])
            onChosen: v => {
                tab.change(z => { z.apps = z.apps.concat([v]); z.on = true; });
                Settings.sidePanels = true;
            }
        }
    }

    Choice {
        title: L.t("All four side panels")
        note: L.t("The switch over them; each keeps its own content")
        options: [[true, L.t("On"), true], [false, L.t("Off"), true]]
        value: Settings.sidePanels
        onChosen: v => Settings.sidePanels = v
    }
}
