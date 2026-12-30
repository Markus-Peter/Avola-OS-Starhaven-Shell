// Colours, background, watch, pointer and sounds.
import QtQuick

Column {
    id: tab
    required property var shell
    signal say(string text)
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
                        onEntered: tab.say(parent.modelData.name)
                        onClicked: dots.chosen(parent.modelData)
                    }
                }
            }
        }
    }

    Choice {
        title: "Day or night"
        options: [["dark", "Dark", true], ["light", "Light", true]]
        value: Settings.mode
        onChosen: v => Settings.mode = v
    }
    Dots {
        title: "Background colour"
        model: Theme.surfaces
        value: Settings.surface
        colourOf: s => s[Theme.mode].s
        accentOf: s => Theme.accents.find(a => a.id === s.accent)[Theme.mode]
        // A background brings its own accent.
        onChosen: s => { Settings.surface = s.id; Settings.accent = s.accent; tab.say(s.name); }
    }
    Dots {
        title: "Accent colour"
        model: Theme.accents
        value: Settings.accent
        colourOf: a => a[Theme.mode]
        onChosen: a => { Settings.accent = a.id; tab.say(a.name); }
    }
    Choice {
        title: "Background picture"
        options: [["shockwave", "Shockwave", true], ["eclipse", "Eclipse", true], ["pulsar", "Pulsar", true], ["bing", "Bing of the day", true], ["own", "My pictures", true]]
        value: Settings.wallpaper
        onChosen: v => Settings.wallpaper = v
    }
    Choice {
        visible: Pictures.bing
        title: "Bing"
        note: Pictures.trouble !== "" ? Pictures.trouble : "Every picture is kept in Pictures/Bing. One download a day."
        options: [["today", "Today's picture", true], ["slides", "Slideshow of the collection", true]]
        value: Settings.bingShow
        onChosen: v => Settings.bingShow = v
    }
    Choice {
        visible: Pictures.own
        title: "My pictures"
        options: [["one", "One picture", true], ["slides", "Slideshow of a folder", true]]
        value: Settings.ownShow
        onChosen: v => Settings.ownShow = v
    }
    Row {
        visible: Pictures.own
        spacing: 10
        PushButton { text: Pictures.slides ? "Choose a folder\u2026" : "Choose a picture\u2026"; onClicked: tab.shell.choosePicture(Pictures.slides) }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: tab.width - 160
            text: (Pictures.slides ? Settings.wallpaperFolder : Settings.wallpaperFile) || "Nothing chosen yet"
            textFormat: Text.PlainText
            elide: Text.ElideMiddle
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
    }
    Choice {
        visible: Pictures.slides
        title: "Order"
        options: [["shuffle", "Shuffle", true], ["name", "By name", true]]
        value: Settings.slideOrder
        onChosen: v => Settings.slideOrder = v
    }
    Slider {
        visible: Pictures.slides
        readonly property var steps: [1, 2, 5, 10, 15, 30, 60, 120, 240, 480, 720, 1440]
        readonly property int minutes: steps[value]
        title: "New picture every"
        to: steps.length - 1
        step: 1
        value: Math.max(0, steps.findIndex(s => s >= Settings.slideMinutes))
        shown: minutes < 60 ? minutes + " min" : minutes === 1440 ? "day" : minutes / 60 + " h"
        onMoved: v => Settings.slideMinutes = steps[v]
    }
    Choice {
        title: "Watch"
        note: "The living watch in the Supernova pictures"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.watch
        onChosen: v => Settings.watch = v
    }
    Choice {
        visible: Settings.watch
        title: "Watch style"
        options: [["hands", "Hands", true], ["comets", "Comets", true], ["orbits", "Orbits", true], ["stars", "Hour stars", true]]
        value: Settings.watchStyle
        onChosen: v => Settings.watchStyle = v
    }
    Choice {
        visible: Settings.watch
        title: "Hour stars"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.watchStars
        onChosen: v => Settings.watchStars = v
    }
    Choice {
        visible: Settings.watch
        title: "Seconds"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.watchSeconds
        onChosen: v => Settings.watchSeconds = v
    }
    Slider {
        title: "See-through bars and pop-ups"
        value: Settings.transparency
        onMoved: v => Settings.transparency = v
    }
    Slider {
        title: "See-through: the window in use"
        to: 90
        value: Settings.seeActive
        onMoved: v => Settings.seeActive = v
    }
    Slider {
        title: "See-through: all other windows"
        to: 90
        value: Settings.seeInactive
        onMoved: v => Settings.seeInactive = v
    }
    Choice {
        title: "Blur behind see-through parts"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.blur
        onChosen: v => Settings.blur = v
    }
    Choice {
        title: "Mouse pointer"
        options: [["classic", "Classic", true], ["wing", "Wing", true]]
        value: Settings.pointerShape
        onChosen: v => Settings.pointerShape = v
    }
    Choice {
        title: "Busy pointer"
        options: [["pulsar", "Pulsar", true], ["shockwave", "Shockwave", true]]
        value: Settings.pointerBusy
        onChosen: v => Settings.pointerBusy = v
    }
    Choice {
        title: "Pointer size"
        options: [[24, "Normal", true], [32, "Large", true], [48, "Larger", true], [64, "Very large", true]]
        value: Settings.pointerSize
        onChosen: v => Settings.pointerSize = v
    }
    Choice {
        title: "Sounds"
        options: [[false, "Off", true], [true, "On", true]]
        value: Settings.sounds
        onChosen: v => Settings.sounds = v
    }
}
