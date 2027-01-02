// The background: a picture of the theme in the accent colour with its living watch,
// or a picture that Pictures.qml chooses. Some themes' pictures move (format motion-1):
// currents and pulses come from a map of the picture, rain, snow and shooting stars are drawn.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: scene
    clip: true

    readonly property bool own: Pictures.current !== ""
    readonly property string design: Theme.papers.some(p => p.id === Settings.wallpaper) ? Settings.wallpaper : Theme.papers[0].id
    readonly property string pkg: Theme.dir + "/wallpapers/" + Theme.themeId + "-" + design + "/contents"

    FileView {
        id: info
        path: scene.pkg + "/scene.json"
        blockLoading: true
        printErrors: false
    }
    readonly property var sheet: {
        try { return JSON.parse(info.text()); } catch (e) { return {}; }
    }
    readonly property var sizes: sheet.sizes ?? Object.keys(sheet.watch?.at ?? {})
    readonly property var watchAt: sheet.watch?.at_by_mode?.[Theme.mode] ?? sheet.watch?.at ?? {}

    // Time adds up times speed, so nothing jumps; the shaders repeat.
    readonly property var motion: sheet.motion?.format === "motion-1" ? sheet.motion : null
    readonly property bool living: !!motion && Settings.motion && Settings.animations && !own && visible
    readonly property var flow: Object.assign({ amp_px: 7, scale_px: 352, speed_px: 10 }, motion?.flow ?? {})
    readonly property var pulse: Object.assign({ rate_hz: 0.36, depth: 0.45 }, motion?.pulse ?? {})
    readonly property var parts: motion?.particles?.[Theme.mode] ?? []
    readonly property real unit: Math.max(1, width) / 1920
    property real flowCells: 0
    property real pulsePhase: 0
    property real fallT: 0
    property real swayT: 0
    // 30 pictures a second: the whole screen is drawn anew each time, also the blur behind windows.
    // It stands still where nobody looks (a full-screen window, a locked or resting screen) and on battery.
    property var barScreen: null
    readonly property bool hidden: Hyprland.monitorFor(barScreen)?.activeWorkspace?.hasFullscreen ?? false
    readonly property bool still: UPower.onBattery || Pictures.away || hidden
    readonly property bool runs: frame.moving && !still
    Timer {
        property double before: 0
        running: scene.runs
        interval: 33
        repeat: true
        onRunningChanged: before = Date.now()
        onTriggered: {
            const now = Date.now(), dt = Math.min(0.1, (now - before) / 1000);
            before = now;
            scene.flowCells = (scene.flowCells + dt * scene.flow.speed_px / Math.max(1, scene.flow.scale_px)) % 32000;
            scene.pulsePhase = (scene.pulsePhase + dt * scene.pulse.rate_hz) % 1;
            scene.fallT = (scene.fallT + dt) % 600;
            scene.swayT = (scene.swayT + 0.7 * dt) % (2 * Math.PI);
        }
    }
    // The picture with the screen's shape, the smallest that still covers it.
    readonly property string size: {
        const want = Math.log(Math.max(1, width) / Math.max(1, height));
        let best = "", bestD = 1e9, bestW = 0;
        for (const s of sizes) {
            const [w, h] = s.split("x").map(Number);
            const d = Math.round(Math.abs(Math.log(w / h) - want) * 100);
            const better = d < bestD || (d === bestD && (w >= width ? (bestW < width || w < bestW) : (bestW < width && w > bestW)));
            if (better) { best = s; bestD = d; bestW = w; }
        }
        return best;
    }
    readonly property int picW: Number(size.split("x")[0]) || 1
    readonly property int picH: Number(size.split("x")[1]) || 1
    readonly property real fill: Math.max(width / picW, height / picH)

    Item {
        id: frame
        readonly property bool ready: base.status === Image.Ready && layer.status === Image.Ready
        readonly property bool moving: scene.living && ready && map.status === Image.Ready && phase.status === Image.Ready
        visible: !scene.own
        anchors.centerIn: parent
        width: scene.picW * scene.fill
        height: scene.picH * scene.fill

        Image {
            id: base
            anchors.fill: parent
            visible: false
            source: scene.size === "" ? "" : "file://" + scene.pkg + (Theme.light ? "/images/" : "/images_dark/") + scene.size + ".jpg"
        }
        Image {
            id: layer
            anchors.fill: parent
            visible: false
            source: scene.size === "" ? "" : "file://" + scene.pkg + "/accent/" + Theme.mode + "/" + scene.size + ".jpg"
        }
        ShaderEffect {
            anchors.fill: parent
            visible: frame.ready && !frame.moving
            property var baseImage: base
            property var accentLayer: layer
            property color accent: Theme.accent
            fragmentShader: Qt.resolvedUrl("accent.frag.qsb")
        }

        Image {
            id: map
            anchors.fill: parent
            visible: false
            source: scene.living ? "file://" + scene.pkg + "/motion/" + Theme.mode + "/" + scene.size + "-rgb.png" : ""
        }
        Image {
            id: phase
            anchors.fill: parent
            visible: false
            source: scene.living ? "file://" + scene.pkg + "/motion/" + Theme.mode + "/" + scene.size + "-a.png" : ""
        }
        ShaderEffect {
            anchors.fill: parent
            visible: frame.moving
            property var baseImage: base
            property var accentLayer: layer
            property var motionRgb: map
            property var motionA: phase
            property color accent: Theme.accent
            property size frameSize: Qt.size(width, height)
            property real amp: scene.flow.amp_px * scene.unit
            property real scale: Math.max(1, scene.flow.scale_px * scene.unit)
            property real flowCells: scene.flowCells
            property real depth: scene.pulse.depth
            property real pulsePhase: scene.pulsePhase
            fragmentShader: Qt.resolvedUrl("motion.frag.qsb")
        }
        Repeater {
            model: frame.moving ? scene.parts.filter(p => p.kind === "rain" || p.kind === "snow") : []
            ShaderEffect {
                required property var modelData
                x: (frame.width - scene.width) / 2
                y: (frame.height - scene.height) / 2
                width: scene.width
                height: scene.height
                blending: true
                property color colour: modelData.colour || "#FFFFFF"
                property size screenSize: Qt.size(width, height)
                property real kind: modelData.kind === "rain" ? 1 : 2
                property real fallT: scene.fallT
                property real swayT: scene.swayT
                property real fScale: scene.unit
                property real angle: (modelData.angle_deg ?? 90) * Math.PI / 180
                property real density: modelData.density || 0
                property point widthRange: Qt.point(...(modelData.kind === "rain" ? modelData.width : modelData.size))
                property point lengthRange: Qt.point(...(modelData.length ?? [0, 0]))
                property point speedRange: Qt.point(...modelData.speed)
                property real sway: modelData.sway || 0
                property real alpha: modelData.alpha ?? 1
                fragmentShader: Qt.resolvedUrl("particles.frag.qsb")
            }
        }
        Repeater {
            model: frame.moving ? scene.parts.filter(p => p.kind === "meteor") : []
            Meteor {
                required property var modelData
                x: (frame.width - scene.width) / 2
                y: (frame.height - scene.height) / 2
                width: scene.width
                height: scene.height
                spec: modelData
                fs: scene.unit
                accent: Theme.accent
                running: scene.runs
            }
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

    // The old picture stays until the new one is ready.
    Image {
        anchors.fill: parent
        visible: scene.own
        source: Pictures.current
        sourceSize: Qt.size(scene.width * 1.5, 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        retainWhileLoading: true
    }
}
