import QtQuick

Column {
    id: part
    signal say(string text)
    spacing: 4

    property var kinds: []
    property string open: ""

    Component.onCompleted: System.ask(["programs"], r => kinds = r)
    function name(kind) { return kind.fits.find(f => f[0] === kind.now)?.[1] ?? (kind.fits.length ? L.t("not chosen") : L.t("no program installed")); }

    Repeater {
        model: part.kinds
        Column {
            id: kind
            required property var modelData
            width: part.width
            spacing: 2
            Line {
                label: L.t(kind.modelData.kind)
                detail: part.name(kind.modelData)
                on: part.open === kind.modelData.kind
                onClicked: part.open = on ? "" : kind.modelData.kind
            }
            Chips {
                visible: part.open === kind.modelData.kind
                x: 10
                width: parent.width - 10
                bottomPadding: 8
                options: kind.modelData.fits.map(f => [f[0], f[1], f[0] === kind.modelData.now])
                onChosen: v => {
                    const what = kind.modelData.kind, chosen = kind.modelData.fits.find(f => f[0] === v)[1];
                    System.ask(["program", what, v], r => { part.kinds = r; part.say(what + ": " + chosen + "."); }, why => part.say(why));
                }
            }
        }
    }
}
