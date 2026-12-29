// Weather from open-meteo.com. It gets the chosen place and nothing else,
// and is only asked while the weather applet is placed somewhere.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool known: false
    property int temperature: 0
    property string icon: "cloud"
    property var places: []         // search results: [name, detail, latitude, longitude]

    function get(url, done) {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            let answer = null;
            try { if (request.status === 200) answer = JSON.parse(request.responseText); } catch (e) {}
            done(answer);
        };
        request.open("GET", url);
        request.send();
    }

    function refresh() {
        if (!Settings.ready || !Settings.isPlaced("weather"))
            return;
        get("https://api.open-meteo.com/v1/forecast?latitude=" + Settings.city[1] + "&longitude=" + Settings.city[2]
            + "&current=temperature_2m,weather_code,is_day", answer => {
            const now = answer?.current;
            root.known = !!now;
            if (!now)
                return;
            root.temperature = Math.round(now.temperature_2m);
            const code = now.weather_code;
            root.icon = code <= 1 ? (now.is_day ? "sun" : "moon") : code <= 3 ? "cloud" : code <= 48 ? "fog"
                : code >= 95 ? "storm" : (code >= 71 && code <= 77) || code >= 85 ? "snow" : "rain";
        });
    }

    function search(name) {
        if (name.trim() === "")
            return;
        get("https://geocoding-api.open-meteo.com/v1/search?count=4&language=de&name=" + encodeURIComponent(name.trim()), answer => {
            root.places = (answer?.results ?? []).map(r => [r.name, [r.admin1, r.country].filter(x => x).join(", "), r.latitude, r.longitude]);
        });
    }

    Connections {
        target: Settings
        function onReadyChanged() { root.refresh(); }
        function onCityChanged() { root.refresh(); }
        function onMainChanged() { if (!root.known) root.refresh(); }
    }
    // Every half hour; every minute while there is no answer yet.
    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: root.known ? 1800000 : 60000
        onTriggered: root.refresh()
    }
}
