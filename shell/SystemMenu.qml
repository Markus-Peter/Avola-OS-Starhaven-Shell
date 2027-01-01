// The Avola menu for everything: Super+Alt+Space, or a click on the logo.
import QtQuick
import Quickshell

Popup {
    id: menu
    applet: "start"
    centred: !shell.fromLogo
    cardWidth: 440
    fullHeight: 34 + 24 + 8 * 34 + 38
    cardHeight: Math.min(fullHeight, 28 + 34 + 24 + 10 + Math.max(1, items.length) * 34)

    property string group: ""
    property string armed: ""

    // name, icon, action, words to find it by, asks twice
    readonly property var groups: [
        [L.t("Apps"), "grid", () => shell.toggle("launcher", null)],
        [L.t("Install and remove"), "box", [
            ["PTLA-portal", () => Apps.open("io.github.markuspeter.PTLA"), "install remove app program software"],
            [L.t("Bazaar"), () => program("io.github.kolunmi.Bazaar", L.t("Bazaar")), "install shop store flatpak"]]],
        [L.t("Settings"), "sliders", [
            [L.t("Date and time"), () => system("time"), "time zone clock hour"],
            [L.t("Language"), () => system("language"), "language translation country dates numbers format"],
            [L.t("Users"), () => system("users"), "new user account password"],
            [L.t("Keyboard"), () => system("keyboard"), "layout language german light backlight"],
            [L.t("Mouse and touchpad"), () => system("pointer"), "scroll pointer tap"],
            [L.t("Gestures"), () => system("gestures"), "touchpad fingers swipe pinch zoom"],
            [L.t("Default programs"), () => system("programs"), "browser mail standard"],
            [L.t("Night light"), () => system("night"), "warm evening blue"],
            [L.t("Start at login"), () => system("start"), "autostart"],
            [L.t("About this computer"), () => system("about"), "version memory processor name secure boot driver key"],
            [L.t("Layout"), () => tab("layout"), "bar dock panel place"],
            [L.t("Bars"), () => tab("bars"), "roundness taskbar weather clock"],
            [L.t("Halo"), () => tab("glow"), "glow shadow windows title bars"],
            [L.t("Look"), () => tab("look"), "theme colour background wallpaper dark light bing picture slideshow"],
            [L.t("Caffeine"), () => tab("power"), "lock sleep screensaver awake"],
            [L.t("Network"), () => shell.toggle("network", null), "wifi wi-fi internet wlan"],
            [L.t("Network, all settings"), () => Apps.open("nm-connection-editor"), "vpn dns cable"],
            [L.t("Bluetooth"), () => shell.toggle("bluetooth", null), "headphones speaker"],
            [L.t("Sound"), () => shell.toggle("sound", null), "volume microphone speaker"],
            [L.t("Screens"), () => shell.toggle("screens", null), "resolution scaling monitor display"],
            [L.t("Workspaces"), () => tab("bars"), "number desktops"],
            [L.t("Printers"), () => Apps.open("system-config-printer"), "print"],
            [L.t("Scan a document"), () => Apps.open("org.gnome.SimpleScan"), "scanner paper pdf"],
            [L.t("Disks"), () => Apps.open("org.gnome.DiskUtility"), "drive usb format"]]],
        [L.t("Tools"), "wrench", [
            [L.t("Screenshot of an area"), () => soon(["avola-screenshot"]), "picture print"],
            [L.t("Screenshot of the screen"), () => soon(["avola-screenshot", "all"]), "picture print"],
            [L.t("Clipboard"), () => shell.toggle("clipboard", null), "copy paste history"],
            [L.t("Dictation"), () => soon(["avola-dictate"]), "speak voice microphone"],
            [L.t("Colour picker"), () => soon(["avola-color"]), "color pipette hex"]]],
        [L.t("Update"), "restart", [
            [L.t("System image"), () => Apps.open("io.github.markuspeter.BootcImageSwitcher"), "slide update system version"],
            [L.t("Apps"), () => soon(["avola-update-apps"]), "update programs"]]],
        [L.t("Help"), "help", [[L.t("Welcome to Avola"), () => shell.welcoming = true, "tour introduction start"], [L.t("All shortcuts"), () => shell.toggle("keys", null), "keys keyboard"]]],
        [L.t("Power"), "power", [
            [L.t("Lock"), () => shell.lock(), "screen"],
            [L.t("Sleep"), () => soon(["systemctl", "suspend"]), "suspend"],
            [L.t("Log out"), () => soon(["hyprctl", "dispatch", "hl.dsp.exit()"]), "leave", true],
            [L.t("Restart"), () => soon(["systemctl", "reboot"]), "reboot", true],
            [L.t("Shut down"), () => soon(["systemctl", "poweroff"]), "power off", true]]]
    ]
    function leaves(g) { return Array.isArray(g[2]) ? g[2].map(e => ({ name: e[0], icon: g[1], act: e[1], words: e[2], twice: e[3] === true, from: g[0] })) : []; }
    readonly property var items: {
        const wanted = search.text.trim().toLowerCase();
        if (wanted !== "")
            return [].concat(...groups.map(leaves)).filter(e => (e.name + " " + e.from + " " + e.words + " " + L.t(e.words)).toLowerCase().includes(wanted))
                // A match in the name comes first.
                .sort((a, b) => b.name.toLowerCase().includes(wanted) - a.name.toLowerCase().includes(wanted));
        if (group !== "")
            return leaves(groups.find(g => g[0] === group));
        return groups.map(g => ({ name: g[0], icon: g[1], act: Array.isArray(g[2]) ? null : g[2], more: true }));
    }

    function tab(name) {
        shell.settingsTab = name;
        if (!shell.settingsWindow)
            shell.toggle("settings", null);
    }
    function system(part) {
        shell.systemPart = part;
        tab("system");
    }
    function program(id, name) {
        if (DesktopEntries.byId(id))
            Apps.open(id);
        else
            Quickshell.execDetached(["notify-send", "-a", "Avola", name, L.t("Not installed yet. With internet it comes by itself after the first start.")]);
    }
    // The menu goes away first, so it is not in the picture.
    function soon(command) { Quickshell.execDetached(["/usr/bin/bash", "-c", 'sleep 0.4; exec "$@"', "menu"].concat(command)); }

    function pick(item) {
        if (!item)
            return;
        if (item.more && !item.act) {
            group = item.name;
            list.currentIndex = 0;
            return;
        }
        if (item.twice && armed !== item.name) {
            armed = item.name;
            return;
        }
        // The action comes first: closing the menu takes this file away.
        const root = shell;
        const from = { group: group, name: item.name, text: search.text };
        item.act();
        if (root.open === "menu")
            root.open = "";
        else if (root.open !== "")
            root.trail = Object.assign(from, { to: root.open });
    }
    // Back from a panel: the same group and line as before.
    function resume() {
        const from = shell.trail;
        if (!from)
            return;
        shell.trail = null;
        group = from.group;
        search.text = from.text;
        const at = Math.max(0, items.findIndex(e => e.name === from.name));
        Qt.callLater(() => { list.currentIndex = at; list.positionViewAtIndex(at, ListView.Contain); });
    }
    function back() {
        let at = 0;
        armed = "";
        if (search.text !== "") {
            search.text = "";
        } else if (group !== "") {
            // Back to the line you came from.
            at = groups.findIndex(g => g[0] === group);
            group = "";
        } else {
            shell.open = "";
            return;
        }
        list.currentIndex = at;
        list.positionViewAtIndex(at, ListView.Contain);
    }

    Rectangle {
        id: field
        width: parent.width
        height: 34
        radius: Theme.corner(height)
        color: Theme.field
        border.width: 1
        border.color: Theme.line

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text
            font.pixelSize: 14
            clip: true
            focus: true
            onTextChanged: { list.currentIndex = 0; menu.armed = ""; }
            onAccepted: menu.pick(menu.items[list.currentIndex])
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onEscapePressed: menu.back()
            // Right goes in, Left goes out. While you search they move in the text.
            Keys.onRightPressed: event => {
                const item = menu.items[list.currentIndex];
                if (text !== "")
                    event.accepted = false;
                else if (item?.more)
                    menu.pick(item);
            }
            Keys.onLeftPressed: event => {
                if (text !== "")
                    event.accepted = false;
                else if (menu.group !== "")
                    menu.back();
            }
            Component.onCompleted: { forceActiveFocus(); menu.resume(); }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text: L.t("Search: time, user, wifi, update")
                color: Theme.text
                opacity: 0.45
                font.pixelSize: 14
            }
        }
    }
    Text {
        id: path
        x: 8
        anchors.top: field.bottom
        height: 24
        verticalAlignment: Text.AlignVCenter
        text: search.text !== "" ? (menu.items.length ? L.t("Results") : L.t("Nothing found")) : menu.group !== "" ? "\u2039  Avola  /  " + menu.group : L.t("Avola")
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
        MouseArea { anchors.fill: parent; enabled: menu.group !== "" && search.text === ""; onClicked: menu.back() }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: path.verticalCenter
        visible: search.text === ""
        text: menu.group !== "" ? L.t("\u2190 back") : menu.items[list.currentIndex]?.more ? L.t("\u2192 open") : ""
        color: Theme.text
        opacity: 0.6
        font.pixelSize: 11
    }
    ListView {
        id: list
        property var seen: null     // where the mouse was last
        anchors.top: path.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: menu.items

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            readonly property bool sure: menu.armed !== "" && menu.armed === modelData.name
            width: ListView.view.width
            height: 34
            radius: Theme.corner(height)
            color: ListView.isCurrentItem ? Qt.alpha(Theme.accent, 0.3) : "transparent"

            Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; name: row.modelData.icon }
            Text {
                x: 40
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                color: row.sure ? Theme.warning : Theme.text
                font.pixelSize: 13
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.sure ? "once more" : row.modelData.more ? "\u203a" : search.text !== "" ? row.modelData.from : ""
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 11
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                // A resting mouse must not take the choice away from the keyboard.
                onPositionChanged: mouse => {
                    const at = mapToItem(null, mouse.x, mouse.y);
                    if (list.seen && Math.abs(at.x - list.seen.x) + Math.abs(at.y - list.seen.y) > 2)
                        list.currentIndex = row.index;
                    list.seen = at;
                }
                onClicked: menu.pick(row.modelData)
            }
        }
    }

    // For the image's test.
    function where() { return group + "|" + (items[list.currentIndex]?.name ?? ""); }
    function type(text) { search.text = text; }
    function enter() { pick(items[list.currentIndex]); }
}
