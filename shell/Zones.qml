// How far ahead of UTC each time zone is now. The system's own data, so every
// city's summer time is right. Outlives the card, which may close meanwhile.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property var offsets: ({})          // minutes; "" is this computer
    property string here: ""
    function ask(zones) {
        System.ask(["offsets"].concat(zones), r => { root.here = r.zone; root.offsets = r.offsets; });
    }
}
