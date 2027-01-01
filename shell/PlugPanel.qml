// PLUG's pop-up: what goes out now, who waits for an answer, every app with its switch.
import QtQuick
import Quickshell

Popup {
    id: panel
    applet: "plug"
    side: ["p1", "p2"].includes(Settings.layoutFor(shell.openScreen).at.plug) ? "left" : "right"
    cardWidth: 370
    cardHeight: Math.min((shell.openScreen?.height ?? 900) - 120, head.height + list.implicitHeight + foot.height + 28 + 20)

    readonly property var shown: Plug.category === "" ? Plug.categories.filter(c => c.devices || (c.apps ?? []).length > 0)
        : Plug.categories.filter(c => c.id === Plug.category)
    readonly property var asks: Plug.category === "" ? Plug.waiting : Plug.waiting.filter(w => w.category === Plug.category)

    Component.onCompleted: Plug.watching = true
    Component.onDestruction: Plug.watching = false

    function picture(icon) {
        return Icons.picture(icon, "application-x-executable");
    }
    function deviceNote(i) {
        return ({ "no-adapter": L.t("This computer has no Bluetooth adapter"), "off": L.t("Off"), "connected": L.t("Connected over Bluetooth"),
            "not-connected": L.t("Not connected"), "listening": i.on ? L.t("Listening, an app is using it") : L.t("Muted"),
            "quiet": i.on ? L.t("On, no app is using it") : L.t("Muted"),
            "on": i.n ? i.n === 1 ? L.t("On, 1 device connected") : L.t("On, %1 devices connected", i.n) : L.t("On, nothing connected") })[i.note] ?? "";
    }
    function appNote(a) {
        if (Plug.armed === "app:" + a.id)
            return L.t("Click again to plug it back in");
        if (a.asks)
            return L.t("New, has to ask before it goes online");
        if (!a.on || Plug.paused)
            return !a.blocked ? L.t("Unplugged") : a.blocked === 1 ? L.t("Unplugged, tried once today") : L.t("Unplugged, tried %1 times today", a.blocked);
        if (a.mode === "lan")
            return L.t("Local network only");
        return a.up || a.down ? L.t("%1 today", "\u2191 " + Plug.bytes(a.up) + "  \u2193 " + Plug.bytes(a.down)) : L.t("Nothing sent today");
    }

    component Pill: Rectangle {
        id: pill
        property string label
        property bool strong: false
        property bool red: false
        signal clicked
        width: text.implicitWidth + 24
        height: 28
        radius: Theme.corner(height)
        color: red ? Theme.warning : strong ? Theme.accent : area.containsMouse ? Theme.line : Theme.field
        Text {
            id: text
            anchors.centerIn: parent
            text: pill.label
            color: pill.red || pill.strong ? Theme.accentText : Theme.text
            font.pixelSize: 12
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
    }
    // Icon, name and a line below it. What is put inside sits at the right.
    component Entry: Rectangle {
        id: entry
        property string icon
        property string name
        property string note
        default property alias control: right.data
        width: parent.width
        height: 42
        radius: Theme.corner(24)
        color: Theme.field
        Image {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            sourceSize: Qt.size(48, 48)
            source: panel.picture(entry.icon)
        }
        Column {
            x: 44
            width: parent.width - x - right.width - 16
            anchors.verticalCenter: parent.verticalCenter
            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: entry.name; color: Theme.text; font.pixelSize: 13 }
            Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: entry.note; color: Theme.text; opacity: 0.6; font.pixelSize: 11 }
        }
        Item {
            id: right
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: childrenRect.width
            height: childrenRect.height
        }
    }

    Column {
        id: head
        width: parent.width
        spacing: 8

        Row {
            spacing: 12
            PlugMark {
                width: 46
                height: 46
                mode: Plug.paused ? "unplugged" : "ripping"
                accent: Plug.paused || Plug.off ? Qt.alpha(Theme.text, 0.6) : Theme.accent
                ink: Theme.text
                ground: Theme.solidCard
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: "PLUG"; color: Theme.accent; font.pixelSize: 22; font.bold: true; font.letterSpacing: 3 }
                Text { text: L.t("Pause Lovely Uplinks Globally"); color: Theme.text; font.pixelSize: 11 }
            }
        }

        Text {
            visible: Plug.off
            width: parent.width
            wrapMode: Text.WordWrap
            color: Theme.text
            font.pixelSize: 12
            text: L.t("PLUG is off: every app is online and nothing is counted.\n\nSwitched on, the apps you have now stay online. An app installed later has to ask before it goes online. What each app sends is counted on this computer only.")
        }
        Pill { visible: Plug.off; width: parent.width; strong: true; label: L.t("Switch PLUG on"); onClicked: Plug.switchOn() }

        Row {
            visible: !Plug.off
            width: parent.width
            Canvas {
                id: spark
                readonly property var values: Plug.st?.spark ?? []
                readonly property color colour: Theme.accent
                width: parent.width - 90
                height: 28
                onValuesChanged: requestPaint()
                onColourChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d");
                    g.reset();
                    if (values.length < 2)
                        return;
                    const most = Math.max(1, ...values);
                    g.strokeStyle = colour;
                    g.lineWidth = 1.6;
                    g.beginPath();
                    values.forEach((v, i) => g.lineTo(i / (values.length - 1) * width, height - 2 - v / most * (height - 4)));
                    g.stroke();
                }
            }
            Column {
                width: 90
                Text { width: 90; horizontalAlignment: Text.AlignRight; text: "\u2191 " + Plug.bytes(Plug.st?.rate?.up, true); color: Theme.text; font.pixelSize: 11 }
                Text { width: 90; horizontalAlignment: Text.AlignRight; text: "\u2193 " + Plug.bytes(Plug.st?.rate?.down, true); color: Theme.text; opacity: 0.7; font.pixelSize: 11 }
            }
        }
        Pill {
            visible: !Plug.off
            width: parent.width
            red: Plug.armed === "all"
            strong: Plug.paused
            label: red ? L.t("Click again to plug everything back in") : Plug.paused ? L.t("Plug everything back in") : L.t("Unplug everything")
            onClicked: Plug.setAll(!Plug.paused)
        }
        Text {
            visible: !Plug.off
            text: L.t("%1 of %2 apps plugged in", Plug.plugged, Plug.total) + (Plug.waiting.length > 0 ? ", " + L.t("%1 waiting for you", Plug.waiting.length) : "")
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }

        // An app waits for an answer.
        Repeater {
            model: panel.asks.slice(0, 1)
            Rectangle {
                id: ask
                required property var modelData
                width: head.width
                height: question.implicitHeight + 20
                radius: Theme.corner(28)
                color: Qt.alpha(Theme.accent, 0.12)
                border.width: 1
                border.color: Theme.accent
                Column {
                    id: question
                    x: 12
                    y: 10
                    width: parent.width - 24
                    spacing: 8
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        text: L.t("%1 wants to go online for the first time: %2, port %3", ask.modelData.name, ask.modelData.host, ask.modelData.port)
                        color: Theme.text
                        font.pixelSize: 12
                    }
                    Row {
                        spacing: 6
                        Pill { strong: true; label: L.t("Allow"); onClicked: Plug.answer(ask.modelData.id, "allow") }
                        Pill { label: L.t("Once"); onClicked: Plug.answer(ask.modelData.id, "once") }
                        Pill { label: L.t("Block"); onClicked: Plug.answer(ask.modelData.id, "block") }
                    }
                }
            }
        }
    }

    Flickable {
        id: scroll
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 10; bottom: foot.top; bottomMargin: 10 }
        contentHeight: list.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: list
            width: scroll.width
            spacing: 10

            Repeater {
                model: panel.shown
                Column {
                    id: group
                    required property var modelData
                    readonly property var apps: modelData.apps ?? []
                    width: list.width
                    spacing: 5

                    Item {
                        width: parent.width
                        height: 28
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: group.modelData.name + (group.modelData.devices || Plug.off ? "" : "  " + L.t("%1 of %2", Plug.online(group.modelData), group.apps.length))
                            color: Theme.text
                            font.pixelSize: 13
                            font.bold: true
                        }
                        // The whole category: shows its state, a click changes it.
                        Pill {
                            readonly property bool on: Plug.online(group.modelData) > 0
                            readonly property bool partly: on && group.apps.some(a => a.allowed && !a.on)
                            anchors.right: parent.right
                            visible: !Plug.off && !Plug.paused && group.apps.some(a => a.allowed)
                            red: Plug.armed === "cat:" + group.modelData.id
                            strong: on && !partly
                            label: red ? L.t("Click again") : partly ? L.t("Partly plugged") : on ? L.t("Plugged") : L.t("Unplugged")
                            onClicked: Plug.setCategory(group.modelData.id, !on)
                        }
                    }
                    Text {
                        visible: !Plug.off && !group.modelData.devices && group.apps.length === 0
                        width: parent.width
                        wrapMode: Text.WordWrap
                        text: L.t("No app here has been online yet. It appears as soon as you open it.")
                        color: Theme.text
                        opacity: 0.6
                        font.pixelSize: 11
                    }
                    Repeater {
                        model: Plug.off ? [] : group.apps
                        Entry {
                            id: appRow
                            required property var modelData
                            readonly property bool on: modelData.on && !Plug.paused
                            readonly property bool red: Plug.armed === "app:" + modelData.id
                            icon: modelData.icon ?? ""
                            name: modelData.name
                            note: panel.appNote(modelData)
                            Rectangle {
                                width: 32
                                height: 32
                                radius: Theme.corner(height)
                                opacity: Plug.paused ? 0.5 : 1
                                color: appRow.red ? Theme.warning : appRow.on ? Qt.alpha(Theme.accent, 0.25) : "transparent"
                                border.width: 1
                                border.color: appRow.red ? Theme.warning : appRow.on ? Theme.accent : Theme.line
                                PlugMark {
                                    anchors.fill: parent
                                    small: true
                                    mode: appRow.on ? "plugged" : "unplugged"
                                    accent: appRow.on ? Theme.accent : Qt.alpha(Theme.text, 0.6)
                                    ink: Theme.text
                                    ground: Theme.field
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: !Plug.paused
                                    onClicked: appRow.modelData.asks ? Plug.answer(appRow.modelData.id, "allow")
                                        : Plug.setApp(appRow.modelData.id, !appRow.modelData.on)
                                }
                            }
                        }
                    }
                    Repeater {
                        model: group.modelData.items ?? []
                        Entry {
                            id: device
                            required property var modelData
                            icon: modelData.icon ?? ""
                            name: modelData.name
                            note: panel.deviceNote(modelData)
                            Pill {
                                visible: device.modelData.switchable !== false
                                strong: !!device.modelData.on
                                label: device.modelData.on ? L.t("On") : L.t("Off")
                                onClicked: Plug.setDevice(device.modelData.id, !device.modelData.on)
                            }
                        }
                    }
                }
            }
        }
    }

    Column {
        id: foot
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 6
        Text {
            visible: Plug.message !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: Plug.message
            color: Theme.warning
            font.pixelSize: 11
        }
        Row {
            spacing: 6
            Pill { label: L.t("Open PLUG"); onClicked: { Plug.openWindow(); panel.shell.open = ""; } }
            Pill { visible: Plug.category !== ""; label: L.t("All categories"); onClicked: Plug.category = "" }
        }
    }
}
