// Which picture is behind everything, when it is not one of the theme's: Bing's picture
// of the day, one picture of yours, or a slideshow. All screens show the same one.
pragma Singleton
import Qt.labs.folderlistmodel
import QtQuick
import Quickshell

Singleton {
    id: root
    readonly property bool bing: Settings.wallpaper === "bing"
    readonly property bool own: Settings.wallpaper === "own"
    readonly property bool slides: (bing && Settings.bingShow === "slides") || (own && Settings.ownShow === "slides")
    property string collection: ""      // Pictures/Bing
    property string trouble: ""         // why today's picture is missing
    readonly property string folder: bing ? collection : own && slides ? Settings.wallpaperFolder : ""
    property var files: []              // by name; Bing's begin with the date
    property var order: []
    property int position: 0
    property bool away: false           // locked or resting: nobody looks, moving pictures stand still

    // "" lets the theme's picture show.
    readonly property string current: bing && !slides ? (files[files.length - 1] ?? "")
        : slides ? (order[position] ?? "")
        : own && Settings.wallpaperFile !== "" ? url(Settings.wallpaperFile) : ""
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }

    FolderListModel {
        id: list
        folder: root.folder === "" ? "file:///nonexistent" : root.url(root.folder)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        caseSensitive: false
        showDirs: false
        sortField: FolderListModel.Name
        onStatusChanged: read.restart()
        onCountChanged: read.restart()
        onFolderChanged: { root.files = []; read.restart(); }
    }
    Timer {
        id: read
        interval: 100
        onTriggered: {
            if (list.status !== FolderListModel.Ready)
                return;
            const found = [];
            for (let i = 0; i < list.count; i++)
                found.push("" + list.get(i, "fileUrl"));
            root.files = root.folder === "" ? [] : found;
        }
    }

    // A new order; the picture on the screen stays where it can.
    function arrange() {
        const now = order[position];
        order = Settings.slideOrder === "shuffle" ? shuffled(files) : files.slice();
        position = Math.max(0, order.indexOf(now));
    }
    function shuffled(all) {
        const out = all.slice();
        for (let i = out.length - 1; i > 0; i--) {
            const k = Math.floor(Math.random() * (i + 1));
            [out[i], out[k]] = [out[k], out[i]];
        }
        return out;
    }
    onFilesChanged: arrange()
    readonly property string how: Settings.slideOrder
    onHowChanged: arrange()

    function next() {
        if (order.length < 2)
            return;
        if (position + 1 < order.length) {
            position++;
            return;
        }
        // All were shown: once more, and not the same one twice in a row.
        const last = order[position];
        const again = Settings.slideOrder === "shuffle" ? shuffled(files) : order;
        if (again[0] === last)
            again.push(again.shift());
        order = again;
        position = 0;
    }
    Timer {
        running: root.slides && root.order.length > 1
        repeat: true
        interval: Math.max(1, Settings.slideMinutes) * 60000
        onTriggered: root.next()
    }

    // Look for today's picture: when Bing is chosen, then every hour. It is loaded once a day.
    function fetch() {
        System.run(["/usr/bin/python3", "-B", Quickshell.shellPath("pictures.py"), "bing"], "", (code, text, error) => {
            if (text !== "")
                collection = text.split("\n")[0];
            trouble = code === 0 ? "" : L.t("Today's picture could not be loaded, the last one stays.");
            soon.running = code !== 0;
        });
    }
    Timer { running: root.bing && Settings.ready; repeat: true; triggeredOnStart: true; interval: 3600000; onTriggered: root.fetch() }
    // Without internet: try again soon.
    Timer { id: soon; interval: 300000; onTriggered: if (root.bing) root.fetch() }

    // done(path), "" when the window was closed.
    function pick(what, done) {
        System.run(["/usr/bin/python3", "-B", Quickshell.shellPath("pictures.py"), "pick", what], "", (code, text) => done(text));
    }
}
