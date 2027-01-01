// "Welcome to Avola": the tour. Texts and pictures come from the KDE system's tour.
// A new app of ours gets a page here right away.
import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: window
    required property var shell
    property int page: 0

    title: "Welcome to Avola"
    // One size only: Hyprland lets such a window float.
    implicitWidth: 880
    implicitHeight: 620
    minimumSize: Qt.size(880, 620)
    maximumSize: Qt.size(880, 620)
    color: Theme.solidCard
    onClosed: shell.welcoming = false

    // name in the list, heading, picture, text, button and what it does
    readonly property var pages: [
        [L.t("Welcome"), L.t("Welcome to Avola OS"), "avola", L.t("Avola wants to be a system you simply use: calm, hard to break, and with good apps close at hand \u2013 for everyday work, for developers and for local AI. This short tour shows what we add.\n\nAvola Starhaven is built on Fedora and Hyprland. Thank you to both communities!")],
        [L.t("Avola menu"), L.t("Everything in one menu"), "menu", L.t("Click the Avola logo in the bar, or press Super (the Windows key) + Alt + Space. Apps, settings, updates and switching off are all in there. Just type what you are looking for: \u201cwifi\u201d, \u201cuser\u201d or \u201cdark\u201d."),
            L.t("Open the Avola menu"), () => shell.toggle("menu", null)],
        [L.t("Shortcuts"), L.t("Fast with the keyboard"), "keys", L.t("Super (the Windows key) + Space searches your apps. Super + Return opens a terminal, Super + E your files, Super + W closes a window, Super + Q puts it into the dock.\n\nWindows arrange themselves side by side. Hold Super and drag with the left mouse button to move one, with the right one to resize it."),
            L.t("Show all shortcuts"), () => shell.toggle("keys", null)],
        ["PTLA", "PTLA-portal", "ptla", L.t("Pick apps from a hand-picked list that keeps growing. See everything installed on this computer, remove what you don't need, and give your app icons the colours of your theme.\n\nA few of the apps are our own and add what we were missing. For everything else there are the great tools of Fedora and many others."),
            L.t("Open PTLA"), () => Apps.open("io.github.markuspeter.PTLA")],
        [L.t("Software"), L.t("Many ways to install apps"), "software", L.t("PTLA is the easy way, but not the only one. Bazaar offers all the apps of Flathub. Gear Lever puts AppImages into your app search and updates them. And Homebrew, which you add in PTLA, brings tools for the terminal.\n\nDropbox is on board: open it once and sign in. From then on it starts by itself, and your folder is in Files."),
            L.t("Open Dropbox"), () => Apps.open("dropbox")],
        ["SLIDE", "SLIDE", "slide", L.t("Your whole system is one image. Update it, keep a version you like, or go back to the one before. Usually this takes commands in a terminal; SLIDE does all of that for you with a few clicks."),
            L.t("Open SLIDE"), () => Apps.open("io.github.markuspeter.BootcImageSwitcher")],
        [L.t("The system"), L.t("An immutable system"), "immutable", L.t("Avola is built on Fedora Atomic: the system part is read-only. That makes it more secure and hard to break by accident. If an update causes trouble, you go back to the version before.\n\nYour own files are not read-only, and going back does not bring them back. So take good care of them and make backups \u2013 you find apps for that in PTLA.")],
        ["PULSE", "PULSE", "pulse", L.t("The bar shows how busy your computer is. Click PULSE there for graphs of the processor with all its cores, the graphics card, memory, disk, network and battery.\n\nPin the panel, and it stays open while you work. You see at once which app needs the most."),
            L.t("Open PULSE"), () => shell.toggle("pulse", null)],
        ["PLUG", "PLUG", "plug", L.t("PLUG shows which apps go online, how much they send and where to. Even rock stars go unplugged sometimes, and the music still plays: one click and an app stays open, but can't go online. Two clicks plug it back in.\n\nPLUG is off until you switch it on, and what it counts stays on your computer. It is not protection against malware."),
            L.t("Open PLUG"), () => Apps.open("io.github.markuspeter.Plug")],
        [L.t("Your look"), L.t("Make it yours"), "look", L.t("From very simple to completely over the top: choose the theme, colours, pictures, bar and dock. Supernova is on board; Midgard and Avola are loaded with one click in the settings, and removed as easily."),
            L.t("Open the look settings"), () => { shell.settingsTab = "look"; shell.toggle("settings", null); }],
        [L.t("Dictation"), L.t("Speak instead of typing"), "dictation", L.t("Press Super + A and talk. Press Super + A again, and your words appear where the cursor is. That is ideal for notes and long messages.\n\nIt works fully offline: no account, no cloud, and your voice never leaves this computer. Only the first time, the speech model is downloaded (about 740 MB).")],
        [L.t("Developers"), L.t("Ready for developers"), "dx", L.t("Docker, Podman and Distrobox for containers, virtual machines with virt-manager, compilers, debuggers and Git tools are ready to use. Editors, AI helpers and more are in PTLA.")]
    ]
    readonly property var now: pages[page]

    // The pictures are drawn in Avola's gold; here they take your accent.
    FileView {
        id: drawing
        path: Quickshell.shellPath("welcome/" + window.now[2] + "-" + Theme.mode + ".svg")
        blockLoading: true
    }
    readonly property string picture: "data:image/svg+xml;base64," + Qt.btoa(drawing.text()
        .replace(/#E6C15A|#B08A1E/gi, "#" + Theme.accent.toString().slice(-6)))

    Item {
        anchors.fill: parent
        anchors.margins: 16
        focus: true
        Keys.onRightPressed: window.page = Math.min(window.pages.length - 1, window.page + 1)
        Keys.onLeftPressed: window.page = Math.max(0, window.page - 1)
        Keys.onEscapePressed: window.shell.welcoming = false

        Column {
            id: names
            width: 170
            spacing: 4
            Repeater {
                model: window.pages
                Line {
                    required property var modelData
                    required property int index
                    label: modelData[0]
                    on: window.page === index
                    onClicked: window.page = index
                }
            }
        }

        Item {
            anchors.left: names.right
            anchors.leftMargin: 20
            anchors.right: parent.right
            height: parent.height - 44

            Image {
                id: drawn
                width: parent.width
                height: 250
                fillMode: Image.PreserveAspectFit
                source: window.picture
                sourceSize: Qt.size(1120, 560)
                asynchronous: false
            }
            Column {
                anchors.top: drawn.bottom
                anchors.topMargin: 16
                width: parent.width
                spacing: 10
                Text { text: window.now[1]; color: Theme.text; font.pixelSize: 22; font.bold: true }
                Text {
                    visible: window.page === 0
                    textFormat: Text.StyledText
                    text: "A Vault Of Lovely Apps".split(" ").map(w => "<font color='" + "#" + Theme.accent.toString().slice(-6) + "'><b>" + w[0] + "</b></font>" + w.slice(1)).join(" ")
                    color: Theme.text
                    font.pixelSize: 15
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: window.now[3]
                    textFormat: Text.PlainText
                    color: Theme.text
                    opacity: 0.85
                    font.pixelSize: 13
                    lineHeight: 1.15
                }
                PushButton {
                    visible: window.now.length > 4
                    text: window.now[4] ?? ""
                    onClicked: window.now[5]()
                }
            }
        }

        Tick {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: L.t("Show at startup")
            on: Settings.welcome
            onClicked: Settings.welcome = !Settings.welcome
        }
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 8
            PushButton { visible: window.page > 0; text: L.t("Back"); onClicked: window.page-- }
            PushButton {
                readonly property bool last: window.page === window.pages.length - 1
                strong: true
                text: last ? L.t("Done") : L.t("Next")
                onClicked: {
                    if (last)
                        window.shell.welcoming = false;
                    else
                        window.page++;
                }
            }
        }
    }
}
