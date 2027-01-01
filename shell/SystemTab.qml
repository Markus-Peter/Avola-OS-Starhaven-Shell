// The page "System": a list on the left, the chosen part on the right.
import QtQuick

Row {
    id: tab
    required property var shell
    signal say(string text)
    spacing: 20
    width: parent.width

    readonly property var parts: [["time", "Date and time"], ["users", "Users"], ["keyboard", "Keyboard"],
        ["pointer", "Mouse and touchpad"], ["gestures", "Gestures"],
        ["programs", "Default programs"], ["night", "Night light"],
        ["start", "Start at login"], ["about", "About"]]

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
        source: ({ time: "SysTime.qml", users: "SysUsers.qml", keyboard: "SysKeyboard.qml", pointer: "SysPointer.qml", gestures: "SysGestures.qml",
            programs: "SysPrograms.qml", night: "SysNight.qml", start: "SysStart.qml", about: "SysAbout.qml" })[tab.shell.systemPart]
        onLoaded: {
            item.say.connect(text => tab.say(text));
            if (item.shell !== undefined)
                item.shell = tab.shell;
        }
    }
}
