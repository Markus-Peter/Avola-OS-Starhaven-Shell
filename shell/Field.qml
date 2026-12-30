// A line to type in.
import QtQuick

Rectangle {
    id: field
    property alias text: input.text
    property string hint: ""
    property bool secret: false
    signal accepted(string text)
    function grab() { input.forceActiveFocus(); }

    height: 28
    radius: Theme.corner(height)
    color: Theme.field
    border.width: 1
    border.color: Theme.line

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        font.pixelSize: 12
        clip: true
        echoMode: field.secret ? TextInput.Password : TextInput.Normal
        activeFocusOnTab: true
        onAccepted: field.accepted(text)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.text === ""
            text: field.hint
            color: Theme.text
            opacity: 0.45
            font.pixelSize: 12
        }
    }
}
