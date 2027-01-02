// Language of the texts, and separately of dates and numbers. Both count from the next login.
import QtQuick
import Quickshell

Column {
    id: part
    property var shell: null
    signal say(string text)
    spacing: 14

    property var all: []                // [locale, country, language]
    property var boards: []
    property string lang: ""            // de_AT
    property string formats: ""         // "" is like the language
    property bool changed: false
    property bool searching: false
    property bool armed: false
    // Every language in its own words: whoever lands in the wrong one finds the way back.
    readonly property var languages: [["en_US", "English"], ["de_DE", "Deutsch"], ["it_IT", "Italiano"], ["fr_FR", "Fran\u00e7ais"],
        ["es_ES", "Espa\u00f1ol"], ["pt_BR", "Portugu\u00eas (Brasil)"], ["hi_IN", "\u0939\u093f\u0928\u094d\u0926\u0940"],
        ["zh_CN", "\u7b80\u4f53\u4e2d\u6587"], ["ru_RU", "\u0420\u0443\u0441\u0441\u043a\u0438\u0439"]]
    readonly property var usual: [["de_AT", L.t("Austria")], ["de_DE", L.t("Germany")], ["de_CH", L.t("Switzerland")],
        ["en_GB", L.t("United Kingdom")], ["en_US", L.t("USA")]]
    readonly property var sample: Qt.locale(formats || lang || "en_US")
    readonly property var found: {
        const wanted = search.text.trim().toLowerCase();
        return !searching || wanted === "" ? [] : all.filter(a => (a[1] + " " + a[2]).toLowerCase().includes(wanted)).slice(0, 8);
    }

    function load() { System.ask(["languages"], r => { all = r.all; lang = r.lang; formats = r.formats; }); }
    Component.onCompleted: {
        load();
        System.ask(["keyboards"], r => boards = r);
        Qt.callLater(() => say(L.t("Changes here count after logging out and in.")));
    }
    function country(code) { return usual.find(u => u[0] === code)?.[1] ?? all.filter(a => a[0] === code).map(a => a[1] + " (" + a[2] + ")")[0] ?? code; }
    function keep(language, format) {
        System.ask(["language-set", language, format], r => {
            if (!r.ok) {
                say(L.t("That did not work."));
                return;
            }
            lang = language;
            formats = format;
            changed = true;
            armed = searching = false;
            search.text = "";
            say(L.t("Saved. It counts after logging out and in."));
        });
    }

    Choice {
        title: L.t("Language of the texts")
        note: L.t("Avola and your apps, as far as they know it")
        options: part.languages.map(l => [l[0], l[1], true])
        // de_AT is "Deutsch" as well.
        value: part.languages.find(l => l[0].split("_")[0] === part.lang.split("_")[0])?.[0] ?? ""
        onChosen: v => part.keep(v, part.formats)
    }
    Choice {
        title: L.t("Dates, numbers and money")
        note: L.t("Can be another country than the language")
        options: [["", L.t("Like the language"), true]].concat(part.usual.map(u => [u[0], u[1], true]),
            part.formats !== "" && !part.usual.some(u => u[0] === part.formats) ? [[part.formats, part.country(part.formats), true]] : [],
            [["more", L.t("More\u2026"), true]])
        value: part.formats
        onChosen: v => {
            if (v === "more")
                part.searching = !part.searching;
            else
                part.keep(part.lang, v);
        }
    }
    Column {
        visible: part.searching
        width: parent.width
        spacing: 4
        Field { id: search; width: parent.width; hint: L.t("Search a country, for example Spain") }
        Repeater {
            model: part.found
            Line {
                required property var modelData
                label: modelData[1] + " (" + modelData[2] + ")"
                onClicked: part.keep(part.lang, modelData[0])
            }
        }
    }
    Rectangle {
        width: parent.width
        height: example.height + 20
        radius: Math.min(14, Theme.corner(28))
        color: Theme.field
        Column {
            id: example
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 3
            Text { text: L.t("This is how it will look"); color: Theme.text; opacity: 0.6; font.pixelSize: 11 }
            Text { text: L.date(new Date(), "long", part.sample); color: Theme.text; font.pixelSize: 14 }
            Text {
                text: Number(1234.56).toLocaleCurrencyString(part.sample) + "  \u00b7  " + new Date().toLocaleDateString(part.sample, Locale.ShortFormat)
                color: Theme.text
                font.pixelSize: 14
            }
        }
    }
    Item {
        width: parent.width
        height: 28
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - change.width - 10
            elide: Text.ElideRight
            readonly property string code: Settings.kbLayout || Settings.kbSystem
            text: L.t("Your keyboard stays as it is: %1", part.boards.find(k => k[0] === code)?.[1] ?? code)
            color: Theme.text
            font.pixelSize: 12
        }
        PushButton { id: change; anchors.right: parent.right; text: L.t("Change\u2026"); onClicked: part.shell.systemPart = "keyboard" }
    }
    Flow {
        width: parent.width
        spacing: 8
        PushButton {
            visible: part.changed
            strong: true
            text: part.armed ? L.t("Click again: open programs are closed") : L.t("Log out now")
            onClicked: {
                if (part.armed)
                    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
                part.armed = true;
            }
        }
        PushButton {
            text: L.t("Use this language on the login screen too")
            onClicked: System.admin(["language", part.lang], "", (ok, why) => part.say(ok ? L.t("The login screen uses this language from the next start.") : why))
        }
    }
}
