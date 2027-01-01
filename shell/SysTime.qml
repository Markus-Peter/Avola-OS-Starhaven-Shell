import QtQuick

Column {
    id: part
    signal say(string text)
    spacing: 14

    property string zone: ""
    property bool auto: true
    property var zones: []
    readonly property var found: {
        const wanted = search.text.trim().toLowerCase().replace(/ /g, "_");
        return wanted === "" ? [] : zones.filter(z => z.toLowerCase().includes(wanted)).slice(0, 8);
    }

    function load() {
        System.ask(["time"], r => { zone = r.zone; auto = r.auto; zones = r.zones; });
    }
    Component.onCompleted: load()

    Text { text: L.t("Time zone") + "  " + part.zone.replace(/_/g, " "); color: Theme.text; font.pixelSize: 13; font.bold: true }
    Field { id: search; width: parent.width; hint: L.t("Search a city, for example London") }
    Column {
        width: parent.width
        visible: part.found.length > 0
        Repeater {
            model: part.found
            Line {
                required property string modelData
                label: modelData.replace(/_/g, " ")
                on: modelData === part.zone
                onClicked: System.setZone(modelData, (ok, why) => {
                    part.say(ok ? L.t("Time zone") + ": " + modelData.replace(/_/g, " ") : why);
                    search.text = "";
                    part.load();
                })
            }
        }
    }
    Choice {
        title: L.t("Time from the internet")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: part.auto
        onChosen: v => System.admin(["internet-time", v ? "on" : "off"], "", (ok, why) => {
            part.say(ok ? (v ? L.t("The time comes from the internet.") : L.t("You set the time yourself.")) : why);
            part.load();
        })
    }
    Column {
        visible: !part.auto
        width: parent.width
        spacing: 5
        Text { text: L.t("Set the time"); color: Theme.text; font.pixelSize: 13; font.bold: true }
        Field {
            width: parent.width
            hint: L.t("%1, then Enter", Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm"))
            onAccepted: v => {
                if (!/^\d{4}-\d\d-\d\d \d\d:\d\d$/.test(v.trim())) {
                    part.say(L.t("Write it like 2027-01-31 18:30."));
                    return;
                }
                System.admin(["clock", v.trim() + ":00"], "", (ok, why) => part.say(ok ? L.t("The time is set.") : why));
            }
        }
    }
    Choice {
        title: L.t("Clock")
        options: [[false, L.t("24 hours"), true], [true, L.t("12 hours"), true]]
        value: Settings.hour12
        onChosen: v => Settings.hour12 = v
    }
}
