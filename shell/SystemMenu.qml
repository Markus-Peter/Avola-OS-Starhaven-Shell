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
        ["Apps", "grid", () => shell.toggle("launcher", null)],
        ["Install and remove", "box", [
            ["PTLA-portal", () => Apps.open("io.github.markuspeter.PTLA"), "install remove app program software"],
            ["Bazaar", () => program("io.github.kolunmi.Bazaar", "Bazaar"), "install shop store flatpak"]]],
        ["Settings", "sliders", [
            ["Date and time", () => system("time"), "time zone clock hour"],
            ["Users", () => system("users"), "new user account password"],
            ["Keyboard", () => system("keyboard"), "layout language german light backlight"],
            ["Mouse and touchpad", () => system("pointer"), "scroll pointer tap"],
            ["Gestures", () => system("gestures"), "touchpad fingers swipe pinch zoom"],
            ["Default programs", () => system("programs"), "browser mail standard"],
            ["Night light", () => system("night"), "warm evening blue"],
            ["Start at login", () => system("start"), "autostart"],
            ["About this computer", () => system("about"), "version memory processor name secure boot driver key"],
            ["Layout", () => tab("layout"), "bar dock panel place"],
            ["Bars", () => tab("bars"), "roundness taskbar weather clock"],
            ["Halo", () => tab("glow"), "glow shadow windows title bars"],
            ["Look", () => tab("look"), "theme colour background wallpaper dark light bing picture slideshow"],
            ["Caffeine", () => tab("power"), "lock sleep screensaver awake"],
            ["Network", () => shell.toggle("network", null), "wifi wi-fi internet wlan"],
            ["Network, all settings", () => Apps.open("nm-connection-editor"), "vpn dns cable"],
            ["Bluetooth", () => shell.toggle("bluetooth", null), "headphones speaker"],
            ["Sound", () => shell.toggle("sound", null), "volume microphone speaker"],
            ["Screens", () => shell.toggle("screens", null), "resolution scaling monitor display"],
            ["Workspaces", () => tab("bars"), "number desktops"],
            ["Printers", () => Apps.open("system-config-printer"), "print"],
            ["Scan a document", () => Apps.open("org.gnome.SimpleScan"), "scanner paper pdf"],
            ["Disks", () => Apps.open("org.gnome.DiskUtility"), "drive usb format"]]],
        ["Tools", "wrench", [
            ["Screenshot of an area", () => soon(["avola-screenshot"]), "picture print"],
            ["Screenshot of the screen", () => soon(["avola-screenshot", "all"]), "picture print"],
            ["Clipboard", () => shell.toggle("clipboard", null), "copy paste history"],
            ["Dictation", () => soon(["avola-dictate"]), "speak voice microphone"],
            ["Colour picker", () => soon(["avola-color"]), "color pipette hex"]]],
        ["Update", "restart", [
            ["System image", () => Apps.open("io.github.markuspeter.BootcImageSwitcher"), "slide update system version"],
            ["Apps", () => soon(["avola-update-apps"]), "update programs"]]],
        ["Help", "help", [["Welcome to Avola", () => shell.welcoming = true, "tour introduction start"], ["All shortcuts", () => shell.toggle("keys", null), "keys keyboard"]]],
        ["Power", "power", [
            ["Lock", () => shell.lock(), "screen"],
            ["Sleep", () => soon(["systemctl", "suspend"]), "suspend"],
            ["Log out", () => soon(["hyprctl", "dispatch", "hl.dsp.exit()"]), "leave", true],
            ["Restart", () => soon(["systemctl", "reboot"]), "reboot", true],
            ["Shut down", () => soon(["systemctl", "poweroff"]), "power off", true]]]
    ]
    function leaves(g) { return Array.isArray(g[2]) ? g[2].map(e => ({ name: e[0], icon: g[1], act: e[1], words: e[2], twice: e[3] === true, from: g[0] })) : []; }
    readonly property var items: {
        const wanted = search.text.trim().toLowerCase();
        if (wanted !== "")
            return [].concat(...groups.map(leaves)).filter(e => (e.name + " " + e.from + " " + e.words).toLowerCase().includes(wanted))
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
            Quickshell.execDetached(["notify-send", "-a", "Avola", name, "Not installed yet. With internet it comes by itself after the first start."]);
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
                text: "Search: time, user, wifi, update"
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
        text: search.text !== "" ? (menu.items.length ? "Results" : "Nothing found") : menu.group !== "" ? "\u2039  Avola  /  " + menu.group : "Avola"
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
        text: menu.group !== "" ? "\u2190 back" : menu.items[list.currentIndex]?.more ? "\u2192 open" : ""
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
