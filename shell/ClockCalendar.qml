// Days of a month, months of a year, years of a decade.
import QtQuick

Item {
    id: cal
    required property date today
    property int view: 0                // 0 days, 1 months, 2 years
    property int year: today.getFullYear()
    property int month: today.getMonth()
    property string marked: ""
    readonly property var lang: L.formats
    readonly property int weekStart: lang.firstDayOfWeek % 7      // Monday here, Sunday in the USA
    readonly property int decade: Math.floor(year / 10) * 10

    function step(n) {
        if (view === 0) {
            const d = new Date(year, month + n, 1);
            year = d.getFullYear();
            month = d.getMonth();
        } else {
            year += view === 1 ? n : n * 10;
        }
    }
    function key(d) { return d.getFullYear() + "-" + d.getMonth() + "-" + d.getDate(); }

    component Arrow: Text {
        id: arrow
        property int by
        text: by < 0 ? "\u2039" : "\u203a"
        color: Theme.text
        font.pixelSize: 24
        anchors.verticalCenter: parent.verticalCenter
        MouseArea { anchors.fill: parent; anchors.margins: -8; onClicked: cal.step(arrow.by) }
    }
    component Cell: Rectangle {
        id: cell
        property string label
        property bool now: false
        property bool weak: false
        property bool chosen: false
        signal clicked
        radius: Theme.corner(Math.min(width, height)) * 0.6
        color: now ? Qt.alpha(Theme.accent, 0.35) : area.containsMouse ? Qt.alpha(Theme.text, 0.08) : "transparent"
        border.width: now || chosen ? 1 : 0
        border.color: now ? Theme.accent : Qt.alpha(Theme.text, 0.5)
        Text {
            anchors.centerIn: parent
            text: cell.label
            color: Theme.text
            opacity: cell.weak ? 0.35 : 1
            font.pixelSize: 13
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: cell.clicked() }
    }

    Item {
        id: head
        width: parent.width
        height: 28
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: cal.view === 0 ? L.date(new Date(cal.year, cal.month, 1), "month")
                : cal.view === 1 ? cal.year : cal.decade + " \u2013 " + (cal.decade + 9)
            color: Theme.text
            font.pixelSize: 14
            font.bold: true
        }
        Row {
            anchors.right: parent.right
            height: parent.height
            spacing: 14
            Arrow { by: -1 }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: L.t("Today")
                color: Theme.text
                font.pixelSize: 12
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: {
                        cal.year = cal.today.getFullYear();
                        cal.month = cal.today.getMonth();
                        cal.marked = "";
                    }
                }
            }
            Arrow { by: 1 }
        }
    }
    Row {
        id: tabs
        anchors.top: head.bottom
        width: parent.width
        Repeater {
            model: [L.t("Days"), L.t("Months"), L.t("Years")]
            Item {
                id: tab
                required property string modelData
                required property int index
                width: tabs.width / 3
                height: 28
                Text { anchors.centerIn: parent; text: tab.modelData; color: Theme.text; font.pixelSize: 12 }
                Rectangle { visible: cal.view === tab.index; anchors.bottom: parent.bottom; width: parent.width; height: 2; color: Theme.accent }
                MouseArea { anchors.fill: parent; onClicked: cal.view = tab.index }
            }
        }
    }
    Item {
        id: body
        anchors { top: tabs.bottom; topMargin: 6; bottom: parent.bottom; left: parent.left; right: parent.right }
        WheelHandler { onWheel: wheel => cal.step(wheel.angleDelta.y < 0 ? 1 : -1) }

        Grid {
            visible: cal.view === 0
            anchors.fill: parent
            columns: 7
            Repeater {
                model: 7
                Text {
                    required property int index
                    width: body.width / 7
                    height: body.height / 7
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: cal.lang.dayName((index + cal.weekStart) % 7, Locale.ShortFormat).replace(".", "")
                    color: Theme.text
                    opacity: 0.7
                    font.pixelSize: 12
                    font.bold: true
                }
            }
            Repeater {
                model: 42
                Cell {
                    required property int index
                    readonly property int lead: (new Date(cal.year, cal.month, 1).getDay() + 7 - cal.weekStart) % 7
                    readonly property var date: new Date(cal.year, cal.month, index - lead + 1)
                    width: body.width / 7
                    height: body.height / 7
                    label: date.getDate()
                    weak: date.getMonth() !== cal.month
                    now: cal.key(date) === cal.key(cal.today)
                    chosen: cal.key(date) === cal.marked
                    onClicked: cal.marked = cal.key(date)
                }
            }
        }
        Grid {
            visible: cal.view === 1
            anchors.fill: parent
            columns: 3
            Repeater {
                model: 12
                Cell {
                    required property int index
                    width: body.width / 3
                    height: body.height / 4
                    label: cal.lang.standaloneMonthName(index, Locale.LongFormat)
                    now: index === cal.today.getMonth() && cal.year === cal.today.getFullYear()
                    onClicked: { cal.month = index; cal.view = 0; }
                }
            }
        }
        Grid {
            visible: cal.view === 2
            anchors.fill: parent
            columns: 3
            Repeater {
                model: 12
                Cell {
                    required property int index
                    readonly property int number: cal.decade - 1 + index
                    width: body.width / 3
                    height: body.height / 4
                    label: number
                    weak: index === 0 || index === 11
                    now: number === cal.today.getFullYear()
                    onClicked: { cal.year = number; cal.view = 1; }
                }
            }
        }
    }
}
