import QtQuick

Column {
    id: part
    signal say(string text)
    spacing: 8

    property var users: []
    property string form: ""        // "", "new", "password" or "remove"
    property var who: null
    property bool admin: false
    property bool busy: false

    function load() { System.ask(["users"], r => users = r); }
    Component.onCompleted: load()

    function show(name, user) {
        form = form === name && who?.login === user?.login ? "" : name;
        who = user;
        admin = false;
        for (const f of [login, fullName, old, first, second])
            f.text = "";
    }
    function finish(ok, why, good) {
        busy = false;
        say(ok ? good : why);
        if (ok)
            form = "";
        load();
    }
    function passwordFine() {
        if (first.text.length < 8)
            say("The password needs at least 8 characters.");
        else if (first.text !== second.text)
            say("The two passwords are not the same.");
        else
            return true;
        return false;
    }
    function save() {
        if (busy || form === "")
            return;
        if (form === "new") {
            if (!/^[a-z_][a-z0-9_-]{0,30}$/.test(login.text)) {
                say("Login name: small letters and numbers, beginning with a letter.");
                return;
            }
            if (!passwordFine())
                return;
            busy = true;
            say("Creating the user\u2026");
            const made = login.text;
            System.newUser(made, fullName.text.trim() || made, admin, first.text,
                (ok, why) => finish(ok, why, made + " can log in now."));
        } else if (form === "password") {
            if (!passwordFine())
                return;
            busy = true;
            const name = who.login;
            const told = (ok, why) => finish(ok, why, "New password for " + name + ".");
            // Your own: the old password is enough.
            if (who.me)
                System.act(["/usr/bin/env", "LC_ALL=C", "passwd"], old.text + "\n" + first.text + "\n" + first.text + "\n",
                    ok => told(ok, "Not changed. Is the old password right? The new one must not be too simple."));
            else
                System.admin(["password", name], first.text + "\n", told);
        }
    }
    function removeUser(files) {
        if (busy)
            return;
        busy = true;
        const name = who.login;
        System.admin(["remove", name, files ? "delete" : "keep"], "", (ok, why) => finish(ok, why,
            name + (files ? " and the files are gone." : " is removed. The files are still in /var/home/" + name + ".")));
    }

    Repeater {
        model: part.users
        Rectangle {
            id: card
            required property var modelData
            width: part.width
            height: 46
            radius: Theme.corner(32)
            color: Theme.field
            Text {
                x: 14
                y: 7
                text: card.modelData.name + (card.modelData.me ? "  (you)" : "")
                textFormat: Text.PlainText
                color: Theme.text
                font.pixelSize: 13
                font.bold: true
            }
            Text {
                x: 14
                y: 25
                text: card.modelData.login + ", " + (card.modelData.admin ? "administrator" : "normal user")
                color: Theme.text
                opacity: 0.6
                font.pixelSize: 11
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                PushButton { text: "Password"; onClicked: part.show("password", card.modelData) }
                PushButton { visible: !card.modelData.me; text: "Remove"; onClicked: part.show("remove", card.modelData) }
            }
        }
    }
    PushButton { text: "New user"; onClicked: part.show("new", null) }

    Column {
        visible: part.form !== ""
        width: parent.width
        spacing: 8
        topPadding: 8

        Text {
            text: part.form === "new" ? "New user" : part.form === "remove" ? "Remove " + (part.who?.login ?? "") + "?" : "New password for " + (part.who?.login ?? "")
            color: Theme.text
            font.pixelSize: 13
            font.bold: true
        }
        Field { id: login; visible: part.form === "new"; width: parent.width; hint: "Login name, for example anna" }
        Field { id: fullName; visible: part.form === "new"; width: parent.width; hint: "Full name" }
        Field { id: old; visible: part.form === "password" && part.who?.me === true; width: parent.width; secret: true; hint: "Password you have now" }
        Field { id: first; visible: part.form === "new" || part.form === "password"; width: parent.width; secret: true; hint: "New password, at least 8 characters" }
        Field { id: second; visible: first.visible; width: parent.width; secret: true; hint: "The same password again"; onAccepted: part.save() }
        Choice {
            visible: part.form === "new"
            title: "Kind"
            note: "An administrator can change the whole computer."
            options: [[false, "Normal user", true], [true, "Administrator", true]]
            value: part.admin
            onChosen: v => part.admin = v
        }
        Row {
            spacing: 6
            PushButton { visible: part.form !== "remove"; strong: true; text: part.busy ? "Please wait" : "Save"; onClicked: part.save() }
            PushButton { visible: part.form === "remove"; strong: true; text: "Remove, keep the files"; onClicked: part.removeUser(false) }
            PushButton { visible: part.form === "remove"; text: "Remove with all files"; onClicked: part.removeUser(true) }
            PushButton { text: "Cancel"; onClicked: part.form = "" }
        }
    }
}
