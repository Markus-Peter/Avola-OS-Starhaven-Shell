import QtQuick

Row {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 24
    width: parent.width

    Column {
        width: (tab.width - 24) / 2
        spacing: 14

        Choice {
            title: "Position"
            note: "All bars and panels"
            options: [["float", "Floating", true], ["attach", "On the edge", true]]
            value: Settings.position
            onChosen: v => Settings.position = v
        }
        Slider {
            title: "Roundness"
            value: Settings.roundness
            onMoved: v => Settings.roundness = v
        }
        Slider {
            title: "Button size"
            from: 50
            value: Settings.buttonSize
            onMoved: v => Settings.buttonSize = v
        }
        Choice {
            title: "Bar text"
            note: "Clock, numbers and the ring of the Avola mark"
            options: [["theme", "Theme", true], ["partner", "Partner", true]]
            value: Settings.barText
            onChosen: v => Settings.barText = v
        }
        // Steps through the colours that go with the accent.
        Row {
            visible: Settings.barText === "partner"
            spacing: 10
            function step(by) {
                Settings.partner = (Settings.partner + by + Theme.partners.length) % Theme.partners.length;
            }
            Text {
                text: "\u25c0"; color: Theme.text; font.pixelSize: 14
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: parent.parent.step(-1) }
            }
            Rectangle { width: 16; height: 16; radius: Theme.corner(16); color: Theme.partnerColor }
            Text {
                text: "\u25b6"; color: Theme.text; font.pixelSize: 14
                MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: parent.parent.step(1) }
            }
            Text {
                text: Theme.partner[0] + "  " + (Settings.partner + 1) + "/" + Theme.partners.length
                color: Theme.text; font.pixelSize: 12
            }
        }
        Slider {
            title: "Workspaces"
            from: 1
            to: 10
            step: 1
            value: Settings.workspaces
            shown: value
            onMoved: v => Settings.workspaces = v
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Super + a number goes there, 0 is the tenth."
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
        Choice {
            title: "Workspaces with several screens"
            note: Settings.workspacesOwn ? "Swiping changes only the screen with the mouse" : "All screens share one row, and each shows one of them"
            options: [[false, "Shared", true], [true, "Each screen its own", true]]
            value: Settings.workspacesOwn
            onChosen: v => Workspaces.choose(v)
        }
        Choice {
            title: "Clock"
            options: [[2, "Two lines", true], [1, "One line", true]]
            value: Settings.clockLines
            onChosen: v => Settings.clockLines = v
        }
    }

    Column {
        width: (tab.width - 24) / 2
        spacing: 14

        Choice {
            title: "Bars show on"
            options: [["main", "First screen", true], ["all", "Every screen", true]]
            value: Settings.screens
            onChosen: v => Settings.screens = v
        }
        Choice {
            visible: Settings.screens === "all"
            title: "Other screens"
            options: [["same", "Same as the first", true], ["own", "Their own", true]]
            value: Settings.otherBars
            onChosen: v => Settings.otherBars = v
        }
        Choice {
            title: "Open apps in the dock"
            options: [["all", "All workspaces", true], ["workspace", "This workspace", true]]
            value: Settings.openApps
            onChosen: v => Settings.openApps = v
        }
        Choice {
            title: "Do not disturb"
            options: [[false, "Off", true], [true, "On", true]]
            value: Settings.dnd
            onChosen: v => Settings.dnd = v
        }

        Text { text: "Weather for " + Settings.city[0]; color: Theme.text; font.pixelSize: 13; font.bold: true }
        Field {
            width: parent.width
            hint: "Another town, then Enter"
            onAccepted: name => Weather.search(name)
        }
        Repeater {
            model: Weather.places
            Line {
                required property var modelData
                label: modelData[0]
                detail: modelData[1]
                onClicked: {
                    Settings.city = [modelData[0], modelData[2], modelData[3]];
                    Weather.places = [];
                    tab.say("Weather for " + Settings.city[0] + ".");
                }
            }
        }
        Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "From open-meteo.com, which receives this place."
            color: Theme.text
            opacity: 0.6
            font.pixelSize: 11
        }
    }
}
