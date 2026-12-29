// The background: a Supernova picture in the accent colour with its living
// watch, or pictures from a folder of your own.
import Qt.labs.folderlistmodel
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: scene
    clip: true

    readonly property bool own: Settings.wallpaper === "own" && Settings.wallpaperFolder !== "" && pictures.count > 0
    readonly property string design: ["shockwave", "eclipse", "pulsar"].includes(Settings.wallpaper) ? Settings.wallpaper : "shockwave"
    readonly property string pkg: Theme.dir + "/wallpapers/supernova-" + design + "/contents"

    FileView {
        id: info
        path: scene.pkg + "/scene.json"
        blockLoading: true
    }
    readonly property var watchAt: JSON.parse(info.text()).watch.at
    // The picture with the screen's shape, the smallest that still covers it.
    readonly property string size: {
        const want = Math.log(Math.max(1, width) / Math.max(1, height));
        let best = "", bestD = 1e9, bestW = 0;
        for (const s in watchAt) {
            const [w, h] = s.split("x").map(Number);
            const d = Math.round(Math.abs(Math.log(w / h) - want) * 100);
            const better = d < bestD || (d === bestD && (w >= width ? (bestW < width || w < bestW) : (bestW < width && w > bestW)));
            if (better) { best = s; bestD = d; bestW = w; }
        }
        return best;
    }
    readonly property int picW: Number(size.split("x")[0])
    readonly property int picH: Number(size.split("x")[1])
    readonly property real fill: Math.max(width / picW, height / picH)

    Item {
        visible: !scene.own
        anchors.centerIn: parent
        width: scene.picW * scene.fill
        height: scene.picH * scene.fill

        Image {
            id: base
            anchors.fill: parent
            visible: false
            source: "file://" + scene.pkg + (Theme.light ? "/images/" : "/images_dark/") + scene.size + ".jpg"
        }
        Image {
            id: layer
            anchors.fill: parent
            visible: false
            source: "file://" + scene.pkg + "/accent/" + Theme.mode + "/" + scene.size + ".jpg"
        }
        ShaderEffect {
            anchors.fill: parent
            visible: base.status === Image.Ready && layer.status === Image.Ready
            property var baseImage: base
            property var accentLayer: layer
            property color accent: Theme.accent
            fragmentShader: Qt.resolvedUrl("accent.frag.qsb")
        }
        WatchFace {
            readonly property var at: scene.watchAt[scene.size]
            visible: Settings.watch && !!at
            radius: at ? at[2] * scene.fill : 100
            k: Math.min(scene.picW, scene.picH) / 1080 * scene.fill
            x: at ? at[0] * scene.fill - width / 2 : 0
            y: at ? at[1] * scene.fill - height / 2 : 0
            style: Settings.watchStyle
            stars: Settings.watchStars
            seconds: Settings.watchSeconds
            accent: Theme.accent
            dark: !Theme.light
        }
    }

    FolderListModel {
        id: pictures
        folder: Settings.wallpaperFolder === "" ? "file:///nonexistent" : "file://" + Settings.wallpaperFolder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
        caseSensitive: false
        showDirs: false
    }
    property int index: 0
    Timer {
        running: scene.own && pictures.count > 1 && Settings.slideMinutes > 0
        repeat: true
        interval: Settings.slideMinutes * 60000
        onTriggered: scene.index = (scene.index + 1) % pictures.count
    }
    Image {
        anchors.fill: parent
        visible: scene.own
        source: scene.own ? pictures.get(scene.index % pictures.count, "fileUrl") : ""
        sourceSize: Qt.size(scene.width * 1.5, 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
}
