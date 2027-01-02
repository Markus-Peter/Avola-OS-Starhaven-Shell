// The first window on the installer stick: language and keyboard, then look around, or install.
// avola-install hands the choice on to the desktop, the driver key window and the installer.
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: window
    required property var shell
    property int chosen: 0      // 0 try, 1 install

    // The language in its own words, and the keyboard that usually goes with it.
    readonly property var languages: [["en_US", "English (US)", "us"], ["de_DE", "Deutsch", "de"], ["it_IT", "Italiano", "it"],
        ["fr_FR", "Fran\u00e7ais", "fr"], ["es_ES", "Espa\u00f1ol", "es"], ["pt_BR", "Portugu\u00eas (Brasil)", "br"],
        ["hi_IN", "\u0939\u093f\u0928\u094d\u0926\u0940", "in:eng"], ["zh_CN", "\u7b80\u4f53\u4e2d\u6587", "cn"],
        ["ru_RU", "\u0420\u0443\u0441\u0441\u043a\u0438\u0439", "ru"]]
    readonly property string language: shell.stickLanguage
    readonly property string keyboard: shell.stickKeyboard
    readonly property string usual: languages.find(l => l[0] === language)?.[2] ?? "us"
    property bool ownKeyboard: false    // chosen by hand, so another language leaves it alone
    property bool searching: false
    property var all: []
    readonly property var found: {
        const wanted = search.text.trim().toLowerCase();
        return !searching || wanted === "" ? [] : all.filter(k => k[1].toLowerCase().includes(wanted)).slice(0, 4);
    }
    Component.onCompleted: {
        System.ask(["keyboards"], r => all = r);
        if (language === "") {
            shell.stickLanguage = languages.find(l => l[0].split("_")[0] === L.lang.split("_")[0])?.[0] ?? "en_US";
            shell.stickKeyboard = Settings.kbSystems[Settings.kbSystems.length - 1];
            ownKeyboard = keyboard !== usual;
        }
    }
    function name(code) { return all.find(k => k[0] === code)?.[1] ?? code; }
    function type(code) {
        ownKeyboard = true;
        searching = false;
        search.text = attempt.text = "";
        shell.stickChoose(language, code);
    }

    WlrLayershell.namespace: "avola-password"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.45)

    function answer(what) { shell.stickAnswer = what; shell.stickAsking = false; }

    component Big: Rectangle {
        id: choice
        required property int number
        property string title
        property string words
        width: (rows.width - 12) / 2
        height: 118
        radius: Theme.corner(28)
        color: window.chosen === number ? Qt.alpha(Theme.accent, 0.16) : Theme.box
        border.width: window.chosen === number ? 2 : 1
        border.color: window.chosen === number ? Theme.accent : Theme.line
        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 18 }
            spacing: 6
            Text { text: choice.title; color: Theme.text; font.pixelSize: 17; font.bold: true }
            Text { width: parent.width; wrapMode: Text.WordWrap; text: choice.words; color: Theme.text; opacity: 0.8; font.pixelSize: 13 }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: window.chosen = choice.number
            onClicked: window.answer(choice.number === 1 ? "install" : "try")
        }
    }

    Item {
        focus: true
        Keys.onLeftPressed: window.chosen = 0
        Keys.onRightPressed: window.chosen = 1
        Keys.onTabPressed: window.chosen = 1 - window.chosen
        Keys.onReturnPressed: window.answer(window.chosen === 1 ? "install" : "try")
        Keys.onEnterPressed: window.answer(window.chosen === 1 ? "install" : "try")
        Keys.onEscapePressed: window.answer("try")
        anchors.fill: parent        // around everything: these keys count while a field has the cursor too

        Rectangle {
            anchors.centerIn: parent
            width: 600
            height: rows.implicitHeight + 52
            radius: Theme.corner(36)
            color: Theme.solidCard
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.7)

            Column {
                id: rows
                x: 26
                y: 26
                width: parent.width - 52
                spacing: 16

                Text { text: L.t("Welcome to Avola"); color: Theme.text; font.pixelSize: 22; font.bold: true }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: L.t("This is the full system, running from your USB stick. Have a look around first, or install it right away.")
                    color: Theme.text
                    font.pixelSize: 14
                    lineHeight: 1.1
                }
                Choice {
                    title: L.t("Language")
                    options: window.languages.map(l => [l[0], l[1], true])
                    value: window.language
                    onChosen: v => window.shell.stickChoose(v, window.ownKeyboard ? window.keyboard : window.languages.find(l => l[0] === v)[2])
                }
                Choice {
                    title: L.t("Keyboard")
                    options: ["us", "de", "at", window.usual, window.keyboard].filter((k, i, list) => list.indexOf(k) === i)
                        .map(k => [k, window.name(k), true]).concat([["more", L.t("More\u2026"), true]])
                    value: window.keyboard
                    onChosen: v => {
                        if (v !== "more")
                            window.type(v);
                        else if (window.searching = !window.searching)
                            search.grab();
                    }
                }
                Column {
                    visible: window.searching
                    width: parent.width
                    spacing: 4
                    Field { id: search; width: parent.width; hint: L.t("Search a layout") }
                    Repeater {
                        model: window.found
                        Line {
                            required property var modelData
                            label: modelData[1]
                            onClicked: window.type(modelData[0])
                        }
                    }
                }
                Field { id: attempt; width: parent.width; hint: L.t("Try your keyboard here") }
                Row {
                    spacing: 12
                    Big { number: 0; title: L.t("Try Avola"); words: L.t("Look around. Nothing on this computer changes.") }
                    Big { number: 1; title: L.t("Install Avola"); words: L.t("Step by step. You confirm before anything is written.") }
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: L.t("You can install at any time: click \"Install Avola\" in the dock.")
                    color: Theme.text
                    opacity: 0.7
                    font.pixelSize: 12
                }
            }
        }
    }
}
