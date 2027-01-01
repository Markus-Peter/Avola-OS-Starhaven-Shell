// Colours, background, watch, pointer and sounds.
import QtQuick

Column {
    id: tab
    required property var shell
    signal say(string text)
    readonly property bool hasWatch: Theme.spec.style.wallpapers.watch !== false
    spacing: 14
    width: parent.width

    component Dots: Column {
        id: dots
        property string title
        property var model
        property string value
        property var colourOf
        property var accentOf: null
        signal chosen(var entry)
        width: parent.width
        spacing: 6
        Text { text: dots.title; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Flow {
            width: parent.width
            spacing: 6
            Repeater {
                model: dots.model
                Rectangle {
                    required property var modelData
                    width: 30
                    height: 30
                    radius: Theme.corner(height)
                    color: dots.colourOf(modelData)
                    border.width: dots.value === modelData.id ? 3 : 1
                    border.color: dots.value === modelData.id ? Theme.text : Qt.alpha(Theme.text, 0.35)
                    // A background shows the accent it brings.
                    Rectangle {
                        visible: dots.accentOf !== null
                        anchors.centerIn: parent
                        width: 10
                        height: 10
                        radius: 5
                        color: visible ? dots.accentOf(parent.modelData) : "transparent"
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: tab.say(L.t(parent.modelData.name))
                        onClicked: dots.chosen(parent.modelData)
                    }
                }
            }
        }
    }

    ThemesPart { onSay: text => tab.say(text) }
    Choice {
        title: L.t("Day or night")
        options: [["dark", L.t("Dark"), true], ["light", L.t("Light"), true]]
        value: Settings.mode
        onChosen: v => Settings.mode = v
    }
    Dots {
        title: L.t("Background colour")
        model: Theme.surfaces
        value: Settings.surface
        colourOf: s => s[Theme.mode].s
        accentOf: s => Theme.accents.find(a => a.id === s.accent)[Theme.mode]
        // A background brings its own accent.
        onChosen: s => { Settings.surface = s.id; Settings.accent = s.accent; tab.say(L.t(s.name)); }
    }
    Dots {
        title: L.t("Accent colour")
        model: Theme.accents
        value: Settings.accent
        colourOf: a => a[Theme.mode]
        onChosen: a => { Settings.accent = a.id; tab.say(L.t(a.name)); }
    }
    Rectangle { width: parent.width; height: 1; color: Theme.line }
    Text { text: L.t("Background picture"); color: Theme.text; font.pixelSize: 13; font.bold: true }
    Row {
        width: parent.width
        spacing: 12
        component Group: Rectangle {
            property alias title: head.title
            property alias note: head.note
            property alias options: head.options
            width: (parent.width - parent.spacing) / 2
            height: head.height + 24
            radius: Math.min(16, Theme.corner(32))
            color: Theme.box
            border.width: 1
            border.color: options.some(o => o[0] === Settings.wallpaper) ? Theme.accent : Theme.line
            Choice {
                id: head
                x: 12
                y: 12
                width: parent.width - 24
                value: Settings.wallpaper
                onChosen: v => Settings.wallpaper = v
            }
        }
        Group {
            title: Theme.name
            note: L.t("Drawn for this theme, in your accent colour")
            options: Theme.papers.map(p => [p.id, L.t(p.name), true])
        }
        Group {
            title: L.t("Your own choice")
            note: L.t("Photos, the same in every theme")
            options: [["bing", L.t("Bing of the day"), true], ["own", L.t("My pictures"), true]]
        }
    }
    Choice {
        visible: Pictures.bing
        title: L.t("Bing")
        note: Pictures.trouble !== "" ? Pictures.trouble : L.t("Every picture is kept in Pictures/Bing. One download a day.")
        options: [["today", L.t("Today's picture"), true], ["slides", L.t("Slideshow of the collection"), true]]
        value: Settings.bingShow
        onChosen: v => Settings.bingShow = v
    }
    Choice {
        visible: Pictures.own
        title: L.t("My pictures")
        options: [["one", L.t("One picture"), true], ["slides", L.t("Slideshow of a folder"), true]]
        value: Settings.ownShow
        onChosen: v => Settings.ownShow = v
    }
    Row {
        visible: Pictures.own
        spacing: 10
        PushButton { text: Pictures.slides ? L.t("Choose a folder\u2026") : L.t("Choose a picture\u2026"); onClicked: tab.shell.choosePicture(Pictures.slides) }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: tab.width - 160
            text: (Pictures.slides ? Settings.wallpaperFolder : Settings.wallpaperFile) || L.t("Nothing chosen yet")
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
    }
    Choice {
        visible: Pictures.slides
        title: L.t("Order")
        options: [["shuffle", L.t("Shuffle"), true], ["name", L.t("By name"), true]]
        value: Settings.slideOrder
        onChosen: v => Settings.slideOrder = v
    }
    Slider {
        visible: Pictures.slides
        readonly property var steps: [1, 2, 5, 10, 15, 30, 60, 120, 240, 480, 720, 1440]
        readonly property int minutes: steps[value]
        title: L.t("New picture every")
        to: steps.length - 1
        step: 1
        value: Math.max(0, steps.findIndex(s => s >= Settings.slideMinutes))
        shown: minutes < 60 ? minutes + " " + L.t("min") : minutes === 1440 ? L.t("day") : minutes / 60 + " " + L.t("h")
        onMoved: v => Settings.slideMinutes = steps[v]
    }
    Choice {
        visible: !!Theme.spec.style.wallpapers.motion
        title: L.t("Moving pictures")
        note: Settings.motion && !Settings.animations ? L.t("Everything stands still now: the little man in the top bar is switched off.")
            : L.t("Northern lights, rain, snow and water. Off saves battery.")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.motion
        onChosen: v => Settings.motion = v
    }
    Choice {
        visible: tab.hasWatch
        title: L.t("Watch")
        note: L.t("The living watch in the theme's pictures")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.watch
        onChosen: v => Settings.watch = v
    }
    Choice {
        visible: tab.hasWatch && Settings.watch
        title: L.t("Watch style")
        options: [["hands", L.t("Hands"), true], ["comets", L.t("Comets"), true], ["orbits", L.t("Orbits"), true], ["stars", L.t("Hour stars"), true]]
        value: Settings.watchStyle
        onChosen: v => Settings.watchStyle = v
    }
    Choice {
        visible: tab.hasWatch && Settings.watch
        title: L.t("Hour stars")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.watchStars
        onChosen: v => Settings.watchStars = v
    }
    Choice {
        visible: tab.hasWatch && Settings.watch
        title: L.t("Seconds")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.watchSeconds
        onChosen: v => Settings.watchSeconds = v
    }
    Slider {
        title: L.t("See-through bars and pop-ups")
        value: Settings.transparency
        onMoved: v => Settings.transparency = v
    }
    Slider {
        title: L.t("See-through: the window in use")
        to: 90
        value: Settings.seeActive
        onMoved: v => Settings.seeActive = v
    }
    Slider {
        title: L.t("See-through: all other windows")
        to: 90
        value: Settings.seeInactive
        onMoved: v => Settings.seeInactive = v
    }
    Choice {
        title: L.t("Blur behind see-through parts")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.blur
        onChosen: v => Settings.blur = v
    }
    Choice {
        title: L.t("Mouse pointer")
        options: Theme.pointer.shapes.map(s => [s, L.t(s[0].toUpperCase() + s.slice(1)), true])
        value: Theme.pointer.shapes.includes(Settings.pointerShape) ? Settings.pointerShape : Theme.pointer.shapes[0]
        onChosen: v => Settings.pointerShape = v
    }
    Choice {
        title: L.t("Busy pointer")
        options: Theme.pointer.busy.map(s => [s, L.t(s[0].toUpperCase() + s.slice(1)), true])
        value: Theme.pointer.busy.includes(Settings.pointerBusy) ? Settings.pointerBusy : Theme.pointer.busy[0]
        onChosen: v => Settings.pointerBusy = v
    }
    Choice {
        title: L.t("Pointer size")
        options: [[24, L.t("Normal"), true], [32, L.t("Large"), true], [48, L.t("Larger"), true], [64, L.t("Very large"), true]]
        value: Settings.pointerSize
        onChosen: v => Settings.pointerSize = v
    }
    Choice {
        title: L.t("Sounds")
        options: [[false, L.t("Off"), true], [true, L.t("On"), true]]
        value: Settings.sounds
        onChosen: v => Settings.sounds = v
    }
}
