// How much of the memory AI models (and games) may use on the graphics chip.
// Behind it: avola-gpu-memory. Only on computers whose graphics chip shares the memory.
import QtQuick

Column {
    id: part
    signal say(string text)
    spacing: 12

    property var info: ({ total: 0, now: 0, auto: 0, set: 0, restart: false })
    property bool own: false
    property int wanted: 0
    property bool busy: false
    readonly property int chosen: own ? wanted : info.auto
    // What is chosen here is already what the computer uses, or will after the next start.
    readonly property bool same: own ? info.set === wanted : info.set === 0 || info.set === info.auto

    function load() {
        System.ask(["ai-memory"], r => {
            info = r;
            own = r.set > 0 && r.set !== r.auto;
            wanted = own ? r.set : r.auto;
        }, why => say(why));
    }
    Component.onCompleted: load()

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: L.t("Your graphics chip borrows memory from the computer. The more it may take, the larger the AI models that fit. It only takes it while it needs it.")
        color: Theme.text
        opacity: 0.7
        font.pixelSize: 12
    }
    Choice {
        title: L.t("Memory for AI models")
        options: [[false, L.t("Automatic"), true], [true, L.t("Own value"), true]]
        value: part.own
        onChosen: v => part.own = v
    }
    Slider {
        visible: part.own
        title: L.t("At most")
        from: 4
        to: Math.max(5, part.info.total - 8)
        step: 1
        value: part.wanted
        shown: value + " GB"
        onMoved: v => part.wanted = v
    }
    // The whole memory as a bar: models on the left, what stays for the system on the right.
    Rectangle {
        width: parent.width
        height: 30
        radius: Theme.corner(height)
        color: Theme.field
        Rectangle {
            width: parent.width * Math.min(1, part.chosen / Math.max(1, part.info.total))
            height: parent.height
            radius: parent.radius
            color: Qt.alpha(Theme.accent, 0.5)
            Text { anchors.centerIn: parent; text: L.t("AI models: %1 GB", part.chosen); color: Theme.text; font.pixelSize: 11 }
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: L.t("System: %1 GB", part.info.total - part.chosen)
            color: Theme.text
            font.pixelSize: 11
        }
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: part.info.restart ? L.t("Saved. It applies after a restart. Until then: %1 GB.", part.info.now) : L.t("In use now: %1 GB.", part.info.now)
        color: Theme.text
        opacity: 0.7
        font.pixelSize: 12
    }
    PushButton {
        visible: !part.same || part.busy
        strong: true
        text: part.busy ? L.t("One moment\u2026") : L.t("Use this")
        onClicked: {
            if (part.busy)
                return;
            part.busy = true;
            System.admin(["ai-memory", part.own ? String(part.wanted) : "auto"], "", (ok, why) => {
                part.busy = false;
                part.say(ok ? L.t("Saved. It applies after a restart.") : why);
                part.load();
            });
        }
    }
}
