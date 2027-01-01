// The page "System": a list on the left, the chosen part on the right.
import QtQuick

Row {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 20
    width: parent.width

    readonly property var parts: [["time", L.t("Date and time")], ["language", L.t("Language")], ["users", L.t("Users")], ["keyboard", L.t("Keyboard")],
        ["pointer", L.t("Mouse and touchpad")], ["gestures", L.t("Gestures")],
        ["programs", L.t("Default programs")], ["night", L.t("Night light")],
        ["start", L.t("Start at login")], ["about", L.t("About")]]

    Column {
        width: 170
        spacing: 2
        Repeater {
            model: tab.parts
            Line {
                required property var modelData
                label: modelData[1]
                on: tab.shell.systemPart === modelData[0]
                onClicked: tab.shell.systemPart = modelData[0]
            }
        }
    }
    Loader {
        width: tab.width - 190
        source: ({ time: "SysTime.qml", language: "SysLanguage.qml", users: "SysUsers.qml", keyboard: "SysKeyboard.qml", pointer: "SysPointer.qml", gestures: "SysGestures.qml",
            programs: "SysPrograms.qml", night: "SysNight.qml", start: "SysStart.qml", about: "SysAbout.qml" })[tab.shell.systemPart]
        onLoaded: {
            item.say.connect(text => tab.say(text));
            if (item.shell !== undefined)
                item.shell = tab.shell;
        }
    }
}
