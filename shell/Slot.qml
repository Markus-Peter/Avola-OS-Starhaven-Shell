// One applet by name, at the size of the bar it sits in.
import QtQuick

Item {
    id: slot
    required property string name
    required property var shell
    required property var barScreen
    property bool vertical: false
    property real k: 1

    implicitWidth: loader.width * k
    implicitHeight: loader.height * k

    Loader {
        id: loader
        width: item?.implicitWidth ?? 0
        height: item?.implicitHeight ?? 0
        scale: slot.k
        transformOrigin: Item.TopLeft
        sourceComponent: ({ menu: menu, clock: clock, weather: weather, terminals: terminals, meters: meters, plug: plug })[slot.name]
    }

    Component { id: menu; AvolaMenu { shell: slot.shell; barScreen: slot.barScreen; vertical: slot.vertical } }
    Component { id: clock; ClockApplet { shell: slot.shell; barScreen: slot.barScreen; vertical: slot.vertical } }
    Component { id: weather; WeatherApplet { shell: slot.shell; barScreen: slot.barScreen; vertical: slot.vertical } }
    Component { id: terminals; TerminalsApplet { vertical: slot.vertical } }
    Component { id: plug; PlugApplet { shell: slot.shell; barScreen: slot.barScreen; vertical: slot.vertical } }
    Component { id: meters; MetersApplet { shell: slot.shell; barScreen: slot.barScreen; vertical: slot.vertical } }
}
